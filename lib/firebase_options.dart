// lib/firebase_options.dart

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  // Удаляем currentPlatform — он не нужен
  static FirebaseOptions get web => FirebaseOptions(
        apiKey: "AIzaSyDcM1frNJX7tDfZiU1fF75QX6G0cRmN2qk", // ← ЗАМЕНИТЕ НА ВАШ
        authDomain: "fridgechef-e053a.firebaseapp.com",    // ← ЗАМЕНИТЕ НА ВАШ
        projectId: "fridgechef-e053a",                    // ← ЗАМЕНИТЕ НА ВАШ
        storageBucket: "fridgechef-e053a.firebasestorage.com",     // ← ЗАМЕНИТЕ НА ВАШ
        messagingSenderId: "888065269077",                // ← ЗАМЕНИТЕ НА ВАШ
        appId: "1:888065269077:web:d717b707930dd3cd5263dc", // ← ЗАМЕНИТЕ НА ВАШ
      );
}