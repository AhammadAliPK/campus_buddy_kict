// Week 12 Step 2 (Way 2, by hand): the five values come from
// google-services.json (Firebase console -> Project settings -> Your apps -> Android; the package
// name is edu.iium.campus_buddy_kict):
//
//   apiKey            <- client[0].api_key[0].current_key
//   appId             <- client[0].client_info.mobilesdk_app_id
//   messagingSenderId <- project_info.project_number
//   projectId         <- project_info.project_id
//   storageBucket     <- project_info.storage_bucket
//
// These values are config, not secrets: they say WHICH project to talk to,
// so this file is committed. Service-account keys are secrets (.gitignore).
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
