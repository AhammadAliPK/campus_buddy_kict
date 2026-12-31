import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'firebase_options.dart is only set up for Android — '
      'run the app on the emulator or a phone, not Edge or Windows.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDwm02olquLguzneQ4H6fT57Nz-ZcXmnCs',
    appId: '1:390491407637:android:23daa962663777243e951c',
    messagingSenderId: '390491407637',
    projectId: 'campus-buddy-2319639',
    storageBucket: 'campus-buddy-2319639.firebasestorage.app',
  );
}
