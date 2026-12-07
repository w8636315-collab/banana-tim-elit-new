import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Isi nilai berikut dari Firebase Console > Project settings > Your apps > Android app.
/// Jangan masukkan password, service-account key, atau private key di sini.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Aplikasi ini dikonfigurasi untuk Android.');
    }
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'ISI_API_KEY_FIREBASE',
    appId: 'ISI_APP_ID_ANDROID',
    messagingSenderId: 'ISI_MESSAGING_SENDER_ID',
    projectId: 'ISI_PROJECT_ID',
  );
}
