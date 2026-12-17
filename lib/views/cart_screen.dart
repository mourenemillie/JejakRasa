import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme.dart';
import '../viewmodels/cart_viewmodel.dart';
import '../viewmodels/notification_viewmodel.dart';

enum _FulfillmentMethod { pickup, delivery }

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  _FulfillmentMethod _method = _FulfillmentMethod.pickup;
  DateTime? _pickupDate;
  TimeOfDay? _pickupTime;
  String _paymentMethod = 'QRIS';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadProfileAddress();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CartViewModel>().fetchCart();
      }
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileAddress() async {
    final user = await SessionService.getUser();
    if (!mounted || user == null || _addressController.text.isNotEmpty) return;
    final address = [
      user.address,
      user.city,
      user.province,
      user.postalCode,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');
    if (address.isNotEmpty) _addressController.text = address;
  }

  Future<void> _choosePickupDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _pickupDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
    );
    if (date != null) setState(() => _pickupDate = date);
  }

  Future<void> _choosePickupTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _pickupTime ?? TimeOfDay.now(),
    );
    if (time != null) setState(() => _pickupTime = time);
  }

  String get _fulfillmentLabel =>
      _method == _FulfillmentMethod.pickup ? 'Pickup' : 'Delivery';

  Future<void> _placeOrder(CartViewModel cart) async {
    if (_method == _FulfillmentMethod.pickup &&
        (_pickupDate == null || _pickupTime == null)) {
      _showMessage('Pilih tanggal dan jam pengambilan terlebih dahulu.');
      return;
    }
    if (_method == _FulfillmentMethod.delivery &&
        _addressController.text.trim().isEmpty) {
      _showMessage('Alamat delivery wajib diisi.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ringkasan Pesanan'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ...cart.lines.map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${line.quantity} x ${line.product.name} - ${_formatRupiah(line.subtotal)}',
                  ),
                ),
              ),
              const Divider(),
              Text('Metode: $_fulfillmentLabel'),
              if (_method == _FulfillmentMethod.pickup)
                Text(
                  'Ambil: ${_pickupDate!.day}/${_pickupDate!.month}/${_pickupDate!.year}, ${_pickupTime!.format(context)}',
                ),
              if (_method == _FulfillmentMethod.delivery)
                Text('Alamat: ${_addressController.text.trim()}'),
              Text('Pembayaran: $_paymentMethod'),
              if (_notesController.text.trim().isNotEmpty)
                Text('Catatan: ${_notesController.text.trim()}'),
              const SizedBox(height: 8),
              Text(
                'Total: ${_formatRupiah(cart.total)}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Konfirmasi Pesan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final receipt = List<CartLine>.of(cart.lines);
    final total = cart.total;
    final fulfillment = _fulfillmentLabel;
    final fulfillmentDetails = _method == _FulfillmentMethod.pickup
        ? '${_pickupDate!.day}/${_pickupDate!.month}/${_pickupDate!.year}, ${_pickupTime!.format(context)}'
        : _addressController.text.trim();
    final paymentMethod = _paymentMethod;
    final notes = _notesController.text.trim();

    setState(() => _isSubmitting = true);
    try {
      await cart.checkout();
      if (!mounted) return;

      final itemSummary = receipt
          .map((line) => '${line.quantity}x ${line.product.name}')
          .join(', ');
      final lineItemsJson = receipt
          .map((line) => {
                'name': line.product.name,
                'quantity': line.quantity,
                'subtotal': line.subtotal,
              })
          .toList();

      await context.read<NotificationViewModel>().addLocalOrderNotification(
            summary: itemSummary,
            total: total,
            fulfillment: fulfillment,
            fulfillmentDetails: fulfillmentDetails,
            paymentMethod: paymentMethod,
            notes: notes,
            lineItems: lineItemsJson,
          );

      setState(() {
        _pickupDate = null;
        _pickupTime = null;
        _notesController.clear();
        _method = _FulfillmentMethod.pickup;
        _paymentMethod = 'QRIS';
      });

      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => _OrderSuccessScreen(
            lines: receipt,
            total: total,
            fulfillment: fulfillment,
            fulfillmentDetails: fulfillmentDetails,
            paymentMethod: paymentMethod,
            notes: notes,
          ),
        ),
      );
    } catch (error) {
      if (mounted) _showMessage(ApiService.errorMessage(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      body: cart.isLoading && cart.lines.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cart.lines.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 56,
                        color: AppColors.primary,
                      ),
                      SizedBox(height: 12),
                      Text('Keranjangmu masih kosong'),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => cart.fetchCart(),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      ...cart.lines.map((line) => _CartLineTile(line: line)),
                      const SizedBox(height: 14),
                      Text(
                        'Penerimaan Pesanan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<_FulfillmentMethod>(
                        segments: const [
                          ButtonSegment(
                            value: _FulfillmentMethod.pickup,
                            label: Text('Pickup'),
                            icon: Icon(Icons.storefront_outlined),
                          ),
                          ButtonSegment(
                            value: _FulfillmentMethod.delivery,
                            label: Text('Delivery'),
                            icon: Icon(Icons.delivery_dining_outlined),
                          ),
                        ],
                        selected: {_method},
                        onSelectionChanged: (value) {
                          setState(() => _method = value.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_method == _FulfillmentMethod.pickup) ...[
                        OutlinedButton.icon(
                          onPressed: _choosePickupDate,
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(
                            _pickupDate == null
                                ? 'Pilih tanggal ambil'
                                : 'Tanggal: ${_pickupDate!.day}/${_pickupDate!.month}/${_pickupDate!.year}',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _choosePickupTime,
                          icon: const Icon(Icons.access_time),
                          label: Text(
                            _pickupTime == null
                                ? 'Pilih jam ambil'
                                : 'Jam: ${_pickupTime!.format(context)}',
                          ),
                        ),
                      ] else
                        TextField(
                          controller: _addressController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Alamat delivery',
                            hintText: 'Masukkan alamat lengkap',
                            alignLabelWithHint: true,
                          ),
                        ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Catatan pesanan (opsional)',
                          hintText: 'Contoh: less ice, tulisan di kue',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Metode Pembayaran',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['QRIS', 'Transfer', 'E-wallet']
                            .map(
                              (method) => ChoiceChip(
                                label: Text(method),
                                selected: _paymentMethod == method,
                                onSelected: (_) =>
                                    setState(() => _paymentMethod = method),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Pesanan'),
                          Text(
                            _formatRupiah(cart.total),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed:
                              _isSubmitting ? null : () => _placeOrder(cart),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Text('Pesan'),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _CartLineTile extends StatefulWidget {
  final CartLine line;

  const _CartLineTile({required this.line});

  @override
  State<_CartLineTile> createState() => _CartLineTileState();
}

class _CartLineTileState extends State<_CartLineTile> {
  bool _isUpdating = false;

  Future<void> _updateQty(CartViewModel cart, int newQty) async {
    setState(() => _isUpdating = true);
    final success = await cart.setQuantity(widget.line.product.id, newQty);
    if (!mounted) return;
    setState(() => _isUpdating = false);
    if (!success && cart.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(cart.errorMessage!)));
    }
  }

  Future<void> _removeItem(CartViewModel cart) async {
    setState(() => _isUpdating = true);
    final success = await cart.removeProduct(widget.line.product.id);
    if (!mounted) return;
    setState(() => _isUpdating = false);
    if (!success && cart.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(cart.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartViewModel>();
    final line = widget.line;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.product.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text('${line.product.formattedPrice} per item'),
                  Text(_formatRupiah(line.subtotal)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Kurangi jumlah',
              onPressed: !_isUpdating && line.quantity > 1
                  ? () => _updateQty(cart, line.quantity - 1)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            _isUpdating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text('${line.quantity}'),
            IconButton(
              tooltip: 'Tambah jumlah',
              onPressed: !_isUpdating &&
                      (line.product.stock <= 0 ||
                          line.quantity < line.product.stock)
                  ? () => _updateQty(cart, line.quantity + 1)
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
            IconButton(
              tooltip: 'Hapus produk',
              onPressed: !_isUpdating ? () => _removeItem(cart) : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderSuccessScreen extends StatelessWidget {
  final List<CartLine> lines;
  final double total;
  final String fulfillment;
  final String fulfillmentDetails;
  final String paymentMethod;
  final String notes;

  const _OrderSuccessScreen({
    required this.lines,
    required this.total,
    required this.fulfillment,
    required this.fulfillmentDetails,
    required this.paymentMethod,
    required this.notes,
  });

  @override
  Widget build(BuildContext context) {
    const statuses = ['Diterima', 'Dibuat', 'Siap', 'Selesai'];
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Berhasil')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.check_circle, size: 72, color: AppColors.primary),
          const SizedBox(height: 12),
          Text(
            'Pesananmu diterima!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text('Metode penerimaan: $fulfillment'),
          Text(fulfillmentDetails),
          Text('Pembayaran: $paymentMethod'),
          if (notes.isNotEmpty) Text('Catatan: $notes'),
          const SizedBox(height: 16),
          ...lines.map(
            (line) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${line.quantity} x ${line.product.name}'),
              trailing: Text(_formatRupiah(line.subtotal)),
            ),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Total'),
            trailing: Text(
              _formatRupiah(total),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < statuses.length; index++)
            ListTile(
              leading: Icon(
                index == 0 ? Icons.check_circle : Icons.radio_button_unchecked,
                color: index == 0 ? AppColors.primary : AppColors.textSecondary,
              ),
              title: Text(statuses[index]),
              dense: true,
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali ke Keranjang'),
          ),
        ],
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