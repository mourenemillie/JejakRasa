import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

class NotificationItemModel {
  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final String createdAt;
  final bool isLocalOrder;
  final Map<String, dynamic>? orderDetail;

  const NotificationItemModel({
    required this.id,
    required this.title,
    required this.message,
    this.type = 'order',
    this.isRead = false,
    required this.createdAt,
    this.isLocalOrder = false,
    this.orderDetail,
  });

  NotificationItemModel copyWith({bool? isRead}) {
    return NotificationItemModel(
      id: id,
      title: title,
      message: message,
      type: type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      isLocalOrder: isLocalOrder,
      orderDetail: orderDetail,
    );
  }

  factory NotificationItemModel.fromApi(Map<String, dynamic> json) {
    return NotificationItemModel(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? 'Notifikasi',
      message: json['message']?.toString() ?? '',
      type: json['type']?.toString() ?? 'info',
      isRead: json['is_read'] == true || json['is_read'] == 1,
      createdAt: json['created_at']?.toString() ?? '',
      isLocalOrder: false,
    );
  }

  Map<String, dynamic> toLocalJson() => {
        'id': id,
        'title': title,
        'message': message,
        'type': type,
        'is_read': isRead,
        'created_at': createdAt,
        'is_local_order': true,
        'order_detail': orderDetail,
      };

  factory NotificationItemModel.fromLocalJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Pesanan Diterima',
      message: json['message']?.toString() ?? '',
      type: json['type']?.toString() ?? 'order',
      isRead: json['is_read'] == true,
      createdAt: json['created_at']?.toString() ?? '',
      isLocalOrder: true,
      orderDetail: json['order_detail'] as Map<String, dynamic>?,
    );
  }
}

class NotificationViewModel extends ChangeNotifier {
  static const _localStorageKey = 'mola_local_order_notifications';

  final List<NotificationItemModel> _localItems = [];
  final List<NotificationItemModel> _serverItems = [];
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<NotificationItemModel> get items => [..._localItems, ..._serverItems];

  int get unreadCount => items.where((item) => !item.isRead).length;

  NotificationViewModel() {
    loadAll();
  }

  Future<void> loadAll({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    await _loadLocalFromPrefs();

    try {
      final response = await ApiService.instance.dio.get('/notifications');
      final rawData = response.data;
      if (rawData is Map<String, dynamic> && rawData['data'] is List) {
        final rawList = rawData['data'] as List;
        _serverItems.clear();
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            _serverItems.add(NotificationItemModel.fromApi(item));
          }
        }
      }
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
    } finally {
      if (!silent) _isLoading = false;
      notifyListeners();
    }
  }

  /// Simpan bukti pesanan dari CartScreen ke notifikasi lokal HP
  Future<void> addLocalOrderNotification({
    required String summary,
    required double total,
    required String fulfillment,
    required String fulfillmentDetails,
    required String paymentMethod,
    required String notes,
    required List<dynamic> lineItems,
  }) async {
    final now = DateTime.now();
    final formattedTime =
        '${now.day}/${now.month}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final newItem = NotificationItemModel(
      id: 'local_${now.millisecondsSinceEpoch}',
      title: 'Pesananmu Diterima!',
      message: '$summary • Total Rp ${total.round()} ($fulfillment)',
      type: 'order',
      isRead: false,
      createdAt: formattedTime,
      isLocalOrder: true,
      orderDetail: {
        'items': lineItems,
        'total': total,
        'fulfillment': fulfillment,
        'fulfillment_details': fulfillmentDetails,
        'payment_method': paymentMethod,
        'notes': notes,
      },
    );

    _localItems.insert(0, newItem);
    notifyListeners();
    await _saveLocalToPrefs();
  }

  /// Tandai satu notifikasi sudah dibaca (lokal maupun server)
  Future<void> markAsRead(NotificationItemModel item) async {
    if (item.isRead) return;

    if (item.isLocalOrder) {
      final index = _localItems.indexWhere((e) => e.id == item.id);
      if (index != -1) {
        _localItems[index] = _localItems[index].copyWith(isRead: true);
        notifyListeners();
        await _saveLocalToPrefs();
      }
      return;
    }

    try {
      await ApiService.instance.dio.put('/notifications/${item.id}/read');
      final index = _serverItems.indexWhere((e) => e.id == item.id);
      if (index != -1) {
        _serverItems[index] = _serverItems[index].copyWith(isRead: true);
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Tandai semua sudah dibaca
  Future<void> markAllAsRead() async {
    for (var i = 0; i < _localItems.length; i++) {
      _localItems[i] = _localItems[i].copyWith(isRead: true);
    }
    await _saveLocalToPrefs();

    for (var i = 0; i < _serverItems.length; i++) {
      _serverItems[i] = _serverItems[i].copyWith(isRead: true);
    }
    notifyListeners();

    try {
      await ApiService.instance.dio.put('/notifications/read-all');
    } catch (_) {}
  }

  /// Hapus satu notifikasi
  Future<void> deleteNotification(NotificationItemModel item) async {
    if (item.isLocalOrder) {
      _localItems.removeWhere((e) => e.id == item.id);
      notifyListeners();
      await _saveLocalToPrefs();
      return;
    }

    try {
      await ApiService.instance.dio.delete('/notifications/${item.id}');
      _serverItems.removeWhere((e) => e.id == item.id);
      notifyListeners();
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
      notifyListeners();
    }
  }

  Future<void> _loadLocalFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_localStorageKey) ?? [];
    _localItems
      ..clear()
      ..addAll(
        rawList.map(
          (str) => NotificationItemModel.fromLocalJson(
            jsonDecode(str) as Map<String, dynamic>,
          ),
        ),
      );
  }

  Future<void> _saveLocalToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _localItems.map((e) => jsonEncode(e.toLocalJson())).toList();
    await prefs.setStringList(_localStorageKey, encoded);
  }
}