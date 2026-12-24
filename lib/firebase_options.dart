import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('Firebase is configured for Android only.');
    }

    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA8iQkilgv5uRthA6xuK8-0Ad2gIAzMZkE',
    appId: '1:1015018497320:android:4bc48c2bef015e7acf5c1d',
    messagingSenderId: '1015018497320',
    projectId: 'campus-buddy-2318072',
    storageBucket: 'campus-buddy-2318072.firebasestorage.app',
  );
}
