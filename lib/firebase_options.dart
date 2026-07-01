// lib/firebase_options.dart
// Generado a partir del google-services.json del proyecto lavaya-7b81f.
// Para iOS: agregar GoogleService-Info.plist en ios/Runner/ y actualizar
// las constantes de la plataforma iOS cuando esté disponible.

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
        // Windows y otros desktops: Firebase se omite en main.dart
        // usando el guard de plataforma, por lo que nunca se llega aquí.
        throw UnsupportedError(
          'DefaultFirebaseOptions: plataforma no soportada: '
          '$defaultTargetPlatform',
        );
    }
  }

  // ─── Android (de google-services.json) ────────────────────────
  static const FirebaseOptions android = FirebaseOptions(
    apiKey:            'AIzaSyAJudLg8NwXiKofclewmh2GQz_MUzrM9ts',
    appId:             '1:428881857793:android:373f2ab7f1024931339f00',
    messagingSenderId: '428881857793',
    projectId:         'lavaya-7b81f',
    storageBucket:     'lavaya-7b81f.firebasestorage.app',
  );

  // ─── iOS (completar con GoogleService-Info.plist cuando esté listo) ──
  // TODO: descargar GoogleService-Info.plist desde Firebase Console →
  //       Configuración del proyecto → iOS → y colocarlo en ios/Runner/.
  //       Luego actualizar los valores de abajo.
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey:            'PENDIENTE',          // GOOGLE_API_KEY de .plist
    appId:             'PENDIENTE',          // GOOGLE_APP_ID de .plist
    messagingSenderId: '428881857793',       // PROJECT_NUMBER (igual que Android)
    projectId:         'lavaya-7b81f',
    storageBucket:     'lavaya-7b81f.firebasestorage.app',
    iosBundleId:       'com.example.lavaya', // ajustar si cambias el Bundle ID
  );

  // ─── Web (no usado en producción, solo si se expande a PWA) ───
  static const FirebaseOptions web = FirebaseOptions(
    apiKey:            'AIzaSyAJudLg8NwXiKofclewmh2GQz_MUzrM9ts',
    appId:             '1:428881857793:web:000000000000000000000', // placeholder
    messagingSenderId: '428881857793',
    projectId:         'lavaya-7b81f',
    storageBucket:     'lavaya-7b81f.firebasestorage.app',
  );
}
