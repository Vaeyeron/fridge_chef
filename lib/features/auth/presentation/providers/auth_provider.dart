import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/auth_repository.dart';
import '../../domain/auth_errors.dart';

final authStateProvider = StreamProvider<User?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges;
});

final authControllerProvider = StateNotifierProvider<AuthController, AsyncValue<void>>((ref) {
  return AuthController(ref.read(authRepositoryProvider));
});

class AuthController extends StateNotifier<AsyncValue<void>> {
  final AuthRepository _repository;
  bool _isProcessing = false; // Флаг для debounce

  AuthController(this._repository) : super(const AsyncData(null));

  // Простая валидация email
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  // Валидация пароля (минимум 8 символов)
  bool _isValidPassword(String password) {
    return password.length >= 8;
  }

  Future<void> signIn(String email, String password) async {
    if (_isProcessing) return;
    
    // Клиентская валидация
    if (!_isValidEmail(email)) {
      state = AsyncError(Exception('Некорректный email'), StackTrace.current);
      return;
    }
    if (!_isValidPassword(password)) {
      state = AsyncError(Exception('Пароль должен быть не менее 8 символов'), StackTrace.current);
      return;
    }

    _isProcessing = true;
    state = const AsyncLoading();
    
    try {
      await _repository.signInWithEmail(email, password);
      state = const AsyncData(null);
    } catch (e, st) {
      final errorCode = (e as FirebaseAuthException).code;
      state = AsyncError(Exception(AuthErrors.getMessage(errorCode)), st);
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> register(String email, String password) async {
    if (_isProcessing) return;

    if (!_isValidEmail(email)) {
      state = AsyncError(Exception('Некорректный email'), StackTrace.current);
      return;
    }
    if (!_isValidPassword(password)) {
      state = AsyncError(Exception('Пароль должен быть не менее 8 символов'), StackTrace.current);
      return;
    }

    _isProcessing = true;
    state = const AsyncLoading();
    
    try {
      await _repository.registerWithEmail(email, password);
      state = const AsyncData(null);
    } catch (e, st) {
      final errorCode = (e as FirebaseAuthException).code;
      state = AsyncError(Exception(AuthErrors.getMessage(errorCode)), st);
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> signInWithGoogle() async {
    if (_isProcessing) return;
    _isProcessing = true;
    state = const AsyncLoading();
    
    try {
      await _repository.signInWithGoogle();
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> sendResetPassword(String email) async {
    if (!_isValidEmail(email)) {
      throw Exception('Некорректный email');
    }
    await _repository.sendPasswordResetEmail(email);
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      await _repository.signOut();
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
  
  Future<void> deleteAccount() async {
     state = const AsyncLoading();
    try {
      await _repository.deleteAccount();
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}