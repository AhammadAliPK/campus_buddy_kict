import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Week 12 — connects the app to my own Firebase project (campus-buddy).
/// Filled in by hand from google-services.json (Android) and
/// GoogleService-Info.plist (iOS). These values identify the project; they
/// are configuration, not secrets, so this file is committed.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ? ios : android;

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyB0yJLaHXGPa7dLn6QgPjm-ZgMPZacoty0', // api_key[0].current_key
    appId: '1:547349499165:android:c4c90519e5f04e0e1225f4', // client[0].client_info.mobilesdk_app_id
    messagingSenderId: '547349499165', // project_info.project_number
    projectId: 'campus-buddy-71fbf', // project_info.project_id
    storageBucket: 'campus-buddy-71fbf.firebasestorage.app', // project_info.storage_bucket
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyAXGPpVysIGu8KRLOKYu_XX34_NiYdNZ1k', // API_KEY
    appId: '1:547349499165:ios:7990afced6c822ca1225f4', // GOOGLE_APP_ID
    messagingSenderId: '547349499165', // GCM_SENDER_ID
    projectId: 'campus-buddy-71fbf', // PROJECT_ID
    storageBucket: 'campus-buddy-71fbf.firebasestorage.app', // STORAGE_BUCKET
    iosBundleId: 'com.saragoreng.campusbuddy', // must match Xcode
  );
}
