import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
        return linux;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCdqmLLT5QzV1rsSK5fEcnpS3ho5qaBXOE',
    appId: '1:320427364740:web:6ed636a994139b3066cdd1',
    messagingSenderId: '320427364740',
    projectId: 'multi-media-930c3',
    authDomain: 'multi-media-930c3.firebaseapp.com',
    storageBucket: 'multi-media-930c3.firebasestorage.app',
    measurementId: 'G-KRMHJF9TB2',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: '320427364740',
    projectId: 'multi-media-930c3',
    storageBucket: 'multi-media-930c3.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: '320427364740',
    projectId: 'multi-media-930c3',
    storageBucket: 'multi-media-930c3.firebasestorage.app',
    iosBundleId: 'REPLACE_ME',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: '320427364740',
    projectId: 'multi-media-930c3',
    storageBucket: 'multi-media-930c3.firebasestorage.app',
    iosBundleId: 'REPLACE_ME',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: '320427364740',
    projectId: 'multi-media-930c3',
    storageBucket: 'multi-media-930c3.firebasestorage.app',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: '320427364740',
    projectId: 'multi-media-930c3',
    storageBucket: 'multi-media-930c3.firebasestorage.app',
  );
}
