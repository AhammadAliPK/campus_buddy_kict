// PLACEHOLDER — replace this whole file with the firebase_options.dart from
// class (Week 12 lab, Step 2: `flutterfire configure`, or filled by hand from
// google-services.json). Until then the app shows a "Firebase not set up"
// screen instead of the sign-in screen.
//
// These values identify the Firebase project — they are config, not secrets,
// so this file is committed (Handout 12 §2d).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Firebase is not configured for web.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
            'Firebase is not configured for $defaultTargetPlatform.');
    }
  }

  // From google-services.json (table in the lab, Step 2).
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'FILL_ME_IN', // api_key[0].current_key
    appId: 'FILL_ME_IN', // client[0].client_info.mobilesdk_app_id
    messagingSenderId: 'FILL_ME_IN', // project_info.project_number
    projectId: 'FILL_ME_IN', // project_info.project_id
    storageBucket: 'FILL_ME_IN', // project_info.storage_bucket
  );

  // From GoogleService-Info.plist (same five values, XML names).
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'FILL_ME_IN',
    appId: 'FILL_ME_IN',
    messagingSenderId: 'FILL_ME_IN',
    projectId: 'FILL_ME_IN',
    storageBucket: 'FILL_ME_IN',
    iosBundleId: 'edu.iium.campusBuddyKict',
  );
}
