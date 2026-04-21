// lib/firebase_options.dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Unsupported platform');
    }
  }

  // ✅ Web config — filled in from your Firebase Console
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyCF38W-3FTGa9XK8kmC-2z6cmI6VPmQlYs",
    authDomain: "publicsafetyapp-e0fda.firebaseapp.com",
    projectId: "publicsafetyapp-e0fda",
    storageBucket: "publicsafetyapp-e0fda.firebasestorage.app",
    messagingSenderId: "408659937482",
    appId: "1:408659937482:web:25a5a33c1f007a3f094c33"
  );


    // ⬇️ Keep your existing Android & iOS configs unchanged
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: 'YOUR_ANDROID_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT.appspot.com',
    iosBundleId: 'YOUR_BUNDLE_ID',
  );
}