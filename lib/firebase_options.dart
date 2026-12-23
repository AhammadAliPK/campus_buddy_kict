import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError('Firebase is only set up for Android.');
  }

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyCWqqF5b09yCP0pA6AgPZBsJ8IFuIbH6SM',
    appId: '1:1051417948835:android:2286c5a7aa25a5415e8516',
    messagingSenderId: '1051417948835',
    projectId: 'campus-buddy-2311655',
    storageBucket: 'campus-buddy-2311655.firebasestorage.app',
  );
}
