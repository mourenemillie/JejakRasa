import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/notification_model.dart';
import '../services/push_notification_service.dart';
import '../theme.dart';
import '../viewmodels/notification_viewmodel.dart';
import 'widgets/catalog_state_views.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String? _token;
  String? _info;
  bool _loading = false;

  Future<void> _enablePush() async {
    setState(() {
      _loading = true;
      _info = null;
    });
    try {
      final t =
          await PushNotificationService.instance.requestPermissionAndGetToken();
      _token = t;
      _info = t == null
          ? 'Izin ditolak atau tidak didukung.'
          : 'Notifikasi push aktif.';
    } catch (e) {
      _info = 'Gagal: $e';
    }
    if (mounted) setState(() => _loading = false);
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Baru saja';
    if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
    if (d.inHours < 24) return '${d.inHours} jam lalu';
    return '${d.inDays} hari lalu';
  }

  IconData _icon(NotificationType t) => switch (t) {
    NotificationType.order => Icons.receipt_long_rounded,
    NotificationType.pickup => Icons.alarm_rounded,
    NotificationType.info => Icons.info_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          IconButton(
            tooltip: 'Tandai semua dibaca',
            icon: const Icon(Icons.done_all_rounded),
            onPressed: vm.unreadCount == 0 ? null : vm.markAllAsRead,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notifikasi push',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aktifkan agar notifikasi tetap muncul saat tab tidak aktif.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: _loading ? null : _enablePush,
                        child: Text(_loading ? 'Memproses...' : 'Aktifkan'),
                      ),
                      if (_token != null)
                        TextButton.icon(
                          onPressed: () => Clipboard.setData(
                            ClipboardData(text: _token!),
                          ),
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Salin token'),
                        ),
                    ],
                  ),
                  if (_info != null) ...[
                    const SizedBox(height: 6),
                    Text(_info!, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (vm.items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: CatalogStateView(
                icon: Icons.notifications_none_rounded,
                title: 'Belum ada notifikasi',
                subtitle: 'Status pesananmu akan muncul di sini.',
              ),
            )
          else
            ...vm.items.map(
              (n) => Dismissible(
                key: ValueKey(n.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => vm.remove(n.id),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: AppColors.accent.withValues(alpha: 0.15),
                  child: const Icon(Icons.delete_outline,
                      color: AppColors.accent),
                ),
                child: Card(
                  child: ListTile(
                    onTap: () => vm.markAsRead(n.id),
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.pastelPink.withValues(alpha: 0.7),
                      child: Icon(_icon(n.type), color: AppColors.primary),
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontWeight:
                            n.isRead ? FontWeight.w500 : FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(n.body),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(_ago(n.createdAt),
                            style: Theme.of(context).textTheme.bodySmall),
                        if (!n.isRead) ...[
                          const SizedBox(height: 6),
                          const CircleAvatar(
                            radius: 4,
                            backgroundColor: AppColors.accent,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}