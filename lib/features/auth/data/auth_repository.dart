import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // ✅ ВАЖНО: Замените 'ВАШ_CLIENT_ID' на реальный Client ID из Google Cloud Console
  // Или удалите clientId, если вы добавили мета-тег в web/index.html
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: '888065269077-mh3h3940pp4dkklv6jfprpo39br71cgo.apps.googleusercontent.com', 
  );

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Отправка письма для сброса пароля
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// Вход по Email/Паролю
  Future<User?> signInWithEmail(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user;
  }

  /// Регистрация по Email/Паролю + отправка верификационного письма
  Future<User?> registerWithEmail(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    // Отправляем письмо верификации сразу после регистрации
    await credential.user?.sendEmailVerification();
    
    return credential.user;
  }

  /// Вход через Google Account
  Future<User?> signInWithGoogle() async {
    try {
      // Запускаем процесс входа
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      // Если пользователь отменил вход (закрыл окно)
      if (googleUser == null) return null; 

      // Получаем токены аутентификации
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Создаем кредиталы Firebase
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Входим в Firebase
      final userCredential = await _auth.signInWithCredential(credential);
      return userCredential.user;
    } catch (e) {
      throw Exception('Ошибка входа через Google: $e');
    }
  }

  /// Выход из аккаунта (и из Firebase, и из Google)
  Future<void> signOut() async {
    await _googleSignIn.signOut(); 
    await _auth.signOut();
  }

  /// Удаление аккаунта (GDPR)
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.delete();
    }
  }
}