import 'package:firebase_core/firebase_core.dart';

class FirebaseConfig {
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA0OBcHfV9WcZGcU5j4O6BrGbM-q8RdaXQ',
    authDomain: 'rootie-app.firebaseapp.com',
    projectId: 'rootie-app',
    storageBucket: 'rootie-app.firebasestorage.app',
    messagingSenderId: '690037676275',
    appId: '1:690037676275:web:4044f641fb9758ed283f86',
  );

  static const String vapidKey =
      'BN8pl4H8TifOnAQNXsNlmRtWmI0zpoxc1vu9P-UxPFM1iF2uUycdZlk2h_9POh6V2M9bGJG-vl8T0UQ9Zx08caQ';
}