import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

// Placeholder: `flutterfire configure` overwrites this file with real values.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError('Firebase is only configured for Android.');
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAozeVT6e7AFUTUKnLgDru1g54RLBAI4Bs',
    appId: '1:267585686507:android:18474ac535b9faeacf67ae',
    messagingSenderId: '267585686507',
    projectId: 'campus-buddy-2312689',
    storageBucket: 'campus-buddy-2312689.firebasestorage.app',
  );
}
