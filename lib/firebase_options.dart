import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'; 

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    // Определяем платформу автоматически
    if (kIsWeb) {
      return web;
    } else {
      // Для Android/iOS — нужно добавить отдельные конфиги
      // Пока используем web как fallback
      return web;
    }
  }

  static FirebaseOptions get web => FirebaseOptions(
        apiKey: "AIzaSyDcM1frNJX7tDfZiU1fF75QX6G0cRmN2qk",
        authDomain: "fridgechef-e053a.firebaseapp.com",
        projectId: "fridgechef-e053a",
        storageBucket: "fridgechef-e053a.firebasestorage.app",
        messagingSenderId: "888065269077",
        appId: "1:888065269077:web:d717b707930dd3cd5263dc",
        measurementId: "G-3FLHEEMF2E", // опционально
      );
}