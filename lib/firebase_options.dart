// Week 12 Lab Step 2 — PLACEHOLDER.
//
// Normally this file is produced by `flutterfire configure` (Way 1) or
// filled by hand from google-services.json (Way 2) — see the lab, Step 2.
// The teacher registers our applicationId (edu.iium.campus_buddy_kict)
// in the shared class Firebase project and hands us this file.
//
// Until that real file is pasted in, the five values below stay
// `FILL_ME_IN` and the app uses the local demo fallback in
// lib/services/auth_service.dart, so the sign-in screen still boots
// and can be screenshotted. Replacing this whole file with the
// teacher's generated file is the ONLY change needed for real
// Firebase Auth — no other code changes.
//
// These five values identify the project; they are not secrets
// (lab Step 16 / handout §2d): commit this file, never commit
// service-account JSON keys or .env secrets.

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
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for this '
          'platform. Re-run flutterfire configure with the teacher '
          'file (lab Step 2).',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'FILL_ME_IN',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'FILL_ME_IN',
    storageBucket: 'FILL_ME_IN.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'FILL_ME_IN',
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'FILL_ME_IN',
    storageBucket: 'FILL_ME_IN.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'FILL_ME_IN',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'FILL_ME_IN',
    storageBucket: 'FILL_ME_IN.appspot.com',
    iosBundleId: 'edu.iium.campusBuddyKict',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'FILL_ME_IN',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'FILL_ME_IN',
    storageBucket: 'FILL_ME_IN.appspot.com',
    iosBundleId: 'edu.iium.campusBuddyKict',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'FILL_ME_IN',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'FILL_ME_IN',
    storageBucket: 'FILL_ME_IN.appspot.com',
  );
}
