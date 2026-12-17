import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/firebase_config.dart';
import 'api_service.dart' show navigatorKey;
import 'package:provider/provider.dart';
import '../models/notification_model.dart';
import '../viewmodels/notification_viewmodel.dart';

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  bool _ready = false;
  bool get isSupported => kIsWeb && _ready;

  Future<void> init() async {
    if (!kIsWeb) return; // untuk sekarang hanya web
    try {
      await Firebase.initializeApp(options: FirebaseConfig.web);
      _ready = true;

      // Pesan yang masuk saat tab sedang dibuka (browser tidak menampilkan
      // notifikasi sistem untuk kasus ini, jadi kita tampilkan sendiri).
      FirebaseMessaging.onMessage.listen((message) {
        final n = message.notification;
        if (n == null) return;
        final ctx = navigatorKey.currentContext;
        if (ctx == null) return;

        // Simpan ke daftar notifikasi di dalam app.
        ctx.read<NotificationViewModel>().add(
          title: n.title ?? 'Notifikasi',
          body: n.body ?? '',
          type: NotificationType.order,
        );

        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(content: Text('${n.title ?? ''}\n${n.body ?? ''}'.trim())),
        );
      });
    } catch (e) {
      debugPrint('Firebase init gagal: $e');
    }
  }

  /// Minta izin notifikasi lalu ambil device token.
  /// Harus dipanggil dari aksi user (tekan tombol), kalau tidak Chrome
  /// bisa memblokir popup izin.
  Future<String?> requestPermissionAndGetToken() async {
    if (!isSupported) return null;
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus != AuthorizationStatus.authorized) {
      return null;
    }
    return messaging.getToken(vapidKey: FirebaseConfig.vapidKey);
  }
}