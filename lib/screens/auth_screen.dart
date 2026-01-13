// lib/screens/auth_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _signIn() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      _showError('Введите email и пароль');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Альтернативный метод: signInWithCredential
      final credential = EmailAuthProvider.credential(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      
      final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);

      // Убедимся, что пользователь существует в Firestore
      await _ensureUserExistsInFirestore(userCredential.user!);

      // Принудительный переход на главный экран
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Ошибка входа';
      if (e.code == 'user-not-found') {
        message = 'Пользователь не найден';
      } else if (e.code == 'wrong-password') {
        message = 'Неверный пароль';
      } else if (e.code == 'invalid-email') {
        message = 'Неверный формат email';
      } else if (e.code == 'too-many-requests') {
        message = 'Слишком много попыток. Попробуйте позже.';
      }
      _showError(message);
    } catch (e) {
      _showError('Неизвестная ошибка: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signUp() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      _showError('Введите email и пароль');
      return;
    }

    if (_passwordController.text.trim().length < 6) {
      _showError('Пароль должен быть минимум 6 символов');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Правильный метод для регистрации
      final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Автоматическое создание пользователя в Firestore
      await _ensureUserExistsInFirestore(userCredential.user!);

      // Принудительный переход на главный экран
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Ошибка регистрации';
      if (e.code == 'email-already-in-use') {
        message = 'Email уже используется';
      } else if (e.code == 'weak-password') {
        message = 'Пароль слишком слабый (минимум 6 символов)';
      } else if (e.code == 'invalid-email') {
        message = 'Неверный формат email';
      } else if (e.code == 'operation-not-allowed') {
        message = 'Регистрация временно недоступна';
      }
      _showError(message);
    } catch (e) {
      _showError('Неизвестная ошибка: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _ensureUserExistsInFirestore(User user) async {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      
      if (!userDoc.exists) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'email': user.email,
          'familyId': null,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Ошибка создания пользователя в Firestore: $e');
      rethrow;
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Вход / Регистрация'),
        backgroundColor: Colors.orange,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: 'Пароль (минимум 6 символов)',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              autocorrect: false,
              autofillHints: const [AutofillHints.password],
            ),
            const SizedBox(height: 24),
            if (_isLoading)
              const CircularProgressIndicator()
            else
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _signIn,
                      child: const Text('Войти', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _signUp,
                      child: const Text('Зарегистрироваться', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
