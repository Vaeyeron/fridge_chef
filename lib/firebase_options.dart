import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        throw UnsupportedError('Android not configured yet.');
      case TargetPlatform.iOS:
        throw UnsupportedError('iOS not configured yet.');
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not supported for this platform.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDcM1frNJX7tDfZiU1fF75QX6G0cRmN2qk',
    appId: '1:888065269077:web:d717b707930dd3cd5263dc',
    messagingSenderId: '888065269077',
    projectId: 'fridgechef-e053a',
    authDomain: 'fridgechef-e053a.firebaseapp.com',
    storageBucket: 'fridgechef-e053a.firebasestorage.app',
  );
}