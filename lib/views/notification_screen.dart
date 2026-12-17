import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme.dart';
import '../viewmodels/notification_viewmodel.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationViewModel>().loadAll();
      }
    });
  }

  void _showOrderDetailSheet(
    BuildContext context,
    NotificationItemModel item,
  ) {
    final detail = item.orderDetail;
    if (detail == null) return;

    final rawItems = (detail['items'] as List?) ?? [];
    final total = (detail['total'] as num?)?.toDouble() ?? 0;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail Pesanan',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text('Waktu Pesan: ${item.createdAt}'),
            Text(
              'Metode: ${detail['fulfillment']} (${detail['fulfillment_details']})',
            ),
            Text('Pembayaran: ${detail['payment_method']}'),
            if ((detail['notes'] as String?)?.isNotEmpty == true)
              Text('Catatan: ${detail['notes']}'),
            const Divider(height: 24),
            ...rawItems.map((e) {
              final map = e as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${map['quantity']} x ${map['name']}'),
                    Text(_formatRupiah((map['subtotal'] as num).toDouble())),
                  ],
                ),
              );
            }),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Bayar',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  _formatRupiah(total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifVm = context.watch<NotificationViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (notifVm.unreadCount > 0)
            TextButton(
              onPressed: () => notifVm.markAllAsRead(),
              child: const Text('Baca Semua'),
            ),
        ],
      ),
      body: notifVm.isLoading && notifVm.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : notifVm.items.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_none_outlined,
                        size: 56,
                        color: AppColors.primary,
                      ),
                      SizedBox(height: 12),
                      Text('Belum ada notifikasi'),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => notifVm.loadAll(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: notifVm.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = notifVm.items[index];
                      return Card(
                        color: item.isRead
                            ? null
                            : AppColors.primary.withValues(alpha: 0.08),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.15),
                            child: Icon(
                              item.type == 'order'
                                  ? Icons.receipt_long_outlined
                                  : Icons.notifications_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          title: Text(
                            item.title,
                            style: TextStyle(
                              fontWeight: item.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(item.message),
                              const SizedBox(height: 4),
                              Text(
                                item.createdAt,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => notifVm.deleteNotification(item),
                          ),
                          onTap: () {
                            notifVm.markAsRead(item);
                            if (item.orderDetail != null) {
                              _showOrderDetailSheet(context, item);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

String _formatRupiah(double value) {
  final digits = value.round().toString();
  final formatted = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) formatted.write('.');
    formatted.write(digits[index]);
  }
  return 'Rp $formatted';
}