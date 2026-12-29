import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase project configuration generated from `android/app/google-services.json`
/// and `ios/Runner/GoogleService-Info.plist`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for this platform.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCXhltaLxqGRWNL7zw0Y0yBT9VR1jPwHlI',
    appId: '1:1001729803691:android:3288abe900f83526c3beee',
    messagingSenderId: '1001729803691',
    projectId: 'kjv-bible-app-vitech',
    storageBucket: 'kjv-bible-app-vitech.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDGj5WIfUzNy1XZjd8h9O4gwCfkhmb0MNY',
    appId: '1:1001729803691:ios:ef0493551a2f991fc3beee',
    messagingSenderId: '1001729803691',
    projectId: 'kjv-bible-app-vitech',
    storageBucket: 'kjv-bible-app-vitech.firebasestorage.app',
    iosBundleId: 'com.example.bibleApp',
  );
}
