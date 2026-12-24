import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError('Firebase is configured for web only.');
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDc5ai7J3e20t2zYAiCPQXOkwjLW4HQR60',
    appId: '1:811575243055:web:296adecd40c41d1485f1da',
    messagingSenderId: '811575243055',
    projectId: 'campus-buddy-2312372',
    authDomain: 'campus-buddy-2312372.firebaseapp.com',
    storageBucket: 'campus-buddy-2312372.firebasestorage.app',
  );
}
