import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/notification_model.dart';
import 'base_viewmodel.dart';

class NotificationViewModel extends ChangeNotifier with SafeNotifier {
  static const _key = 'notifications';
  static const _maxItems = 50;

  List<NotificationModel> items = [];
  final List<Timer> _timers = [];

  int get unreadCount => items.where((n) => !n.isRead).length;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        items = list
            .map((e) => NotificationModel.fromJson(
                  Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        items = [];
      }
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  void add({
    required String title,
    required String body,
    NotificationType type = NotificationType.info,
  }) {
    final now = DateTime.now();
    items.insert(
      0,
      NotificationModel(
        id: now.microsecondsSinceEpoch.toString(),
        title: title,
        body: body,
        type: type,
        createdAt: now,
      ),
    );
    if (items.length > _maxItems) items = items.sublist(0, _maxItems);
    notifyListeners();
    _save();
  }

  void markAsRead(String id) {
    final i = items.indexWhere((n) => n.id == id);
    if (i == -1 || items[i].isRead) return;
    items[i] = items[i].copyWith(isRead: true);
    notifyListeners();
    _save();
  }

  void markAllAsRead() {
    items = items.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    _save();
  }

  void remove(String id) {
    items.removeWhere((n) => n.id == id);
    notifyListeners();
    _save();
  }

  /// MOCK: tidak ada endpoint pesanan di server, jadi status pesanan
  /// disimulasikan dengan Timer. Jeda sengaja singkat untuk demo.
  /// Nanti diganti notifikasi dari server (FCM).
  void simulateOrder({required bool isPickup, required String details}) {
    add(
      title: 'Pesananmu diterima',
      body: 'Terima kasih sudah memesan di Rootie.',
      type: NotificationType.order,
    );
    if (isPickup) {
      add(
        title: 'Pengingat pickup',
        body: 'Jangan lupa ambil pesananmu: $details',
        type: NotificationType.pickup,
      );
    }
    void later(int seconds, String title, String body) {
      _timers.add(Timer(Duration(seconds: seconds), () {
        add(title: title, body: body, type: NotificationType.order);
      }));
    }

    later(10, 'Pesananmu sedang dibuat', 'Kue-kue sedang disiapkan.');
    later(
      25,
      isPickup ? 'Pesanan siap diambil' : 'Pesanan sedang diantar',
      isPickup
          ? 'Pesananmu sudah siap, silakan datang ke toko.'
          : 'Kurir sedang menuju alamatmu.',
    );
    later(40, 'Pesanan selesai', 'Pesanan selesai, terima kasih!');
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }
}