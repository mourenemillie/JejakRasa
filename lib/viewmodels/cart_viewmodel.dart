import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../services/api_service.dart';

class CartLine {
  final int? itemId;
  final ProductModel product;
  final int quantity;
  final double subtotal;

  const CartLine({
    this.itemId,
    required this.product,
    required this.quantity,
    double? subtotal,
    double? serverSubtotal,
  }) : subtotal = subtotal ?? serverSubtotal ?? 0;
}

class CartViewModel extends ChangeNotifier {
  final Map<int, CartLine> _lines = {};
  double _serverTotal = 0;
  int _serverItemCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  List<CartLine> get lines => List.unmodifiable(_lines.values);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Langsung ambil dari API tanpa hitung manual
  int get itemCount => _serverItemCount;
  double get total => _serverTotal;

  /// 1. GET /cart - Sinkronisasi keranjang dari server
  Future<void> fetchCart({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final response = await ApiService.instance.dio.get('/cart');
      _syncFromResponse(response.data);
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
    } finally {
      if (!silent) _isLoading = false;
      notifyListeners();
    }
  }

  /// 2. POST /cart/items - Tambah produk ke keranjang server
  Future<bool> addProduct(ProductModel product, [int quantity = 1]) async {
    _errorMessage = null;
    if (!product.isAvailable || quantity < 1) {
      _errorMessage = 'Produk sedang tidak tersedia.';
      return false;
    }

    final current = _lines[product.id]?.quantity ?? 0;
    if (product.stock > 0 && current + quantity > product.stock) {
      _errorMessage = 'Stok habis! Maksimal pembelian ${product.stock} item.';
      return false;
    }

    try {
      final response = await ApiService.instance.dio.post(
        '/cart/items',
        data: {
          'product_id': product.id,
          'quantity': quantity,
        },
      );
      // Simpan cache stok asli sebelum sync dari server
      _lines[product.id] = CartLine(
        itemId: _lines[product.id]?.itemId,
        product: product,
        quantity: current + quantity,
        subtotal: 0,
      );
      _syncFromResponse(response.data);
      await fetchCart(silent: true);
      return true;
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  /// 3. PUT /cart/items/{itemId} - Ubah jumlah barang di keranjang server
  Future<bool> setQuantity(int productId, int quantity) async {
    _errorMessage = null;
    final line = _lines[productId];
    if (line == null || quantity < 1) {
      _errorMessage = 'Jumlah tidak valid.';
      return false;
    }

    if (line.product.stock > 0 && quantity > line.product.stock) {
      _errorMessage =
          'Stok habis! Maksimal pembelian ${line.product.stock} item.';
      return false;
    }

    final targetId = line.itemId ?? productId;

    try {
      final response = await ApiService.instance.dio.put(
        '/cart/items/$targetId',
        data: {'quantity': quantity},
      );
      _syncFromResponse(response.data);
      await fetchCart(silent: true);
      return true;
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  /// 4. DELETE /cart/items/{itemId} - Hapus satu item dari keranjang server
  Future<bool> removeProduct(int productId) async {
    _errorMessage = null;
    final line = _lines[productId];
    if (line == null) return false;

    final targetId = line.itemId ?? productId;

    try {
      final response =
          await ApiService.instance.dio.delete('/cart/items/$targetId');
      _lines.remove(productId);
      _syncFromResponse(response.data);
      await fetchCart(silent: true);
      return true;
    } catch (e) {
      _errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  /// 5. DELETE /cart - Kosongkan keranjang saat checkout
  Future<void> checkout() async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      await ApiService.instance.dio.delete('/cart');
      clearLocal();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearLocal() {
    _lines.clear();
    _serverTotal = 0;
    _serverItemCount = 0;
    notifyListeners();
  }

  void _syncFromResponse(dynamic rawData) {
    if (rawData is! Map<String, dynamic>) return;
    final data = rawData['data'];
    if (data == null) return;

    if (data is Map<String, dynamic>) {
      final rawTotal =
          data['total'] ?? data['total_price'] ?? data['grand_total'];
      if (rawTotal != null) {
        _serverTotal = double.tryParse(rawTotal.toString()) ?? 0;
      }

      final rawCount = data['total_items'] ??
          data['total_quantity'] ??
          data['item_count'] ??
          data['count'];
      if (rawCount != null) {
        _serverItemCount = int.tryParse(rawCount.toString()) ?? 0;
      }

      final items = data['items'] ?? data['cart_items'];
      if (items is List) {
        _parseItemsList(items);
        if (rawCount == null) {
          _serverItemCount = items.length;
        }
      } else if (data['product'] is Map<String, dynamic>) {
        _parseSingleItem(data);
      }
    } else if (data is List) {
      _parseItemsList(data);
      final metaTotal = rawData['total'] ?? rawData['meta']?['total_price'];
      if (metaTotal != null) {
        _serverTotal = double.tryParse(metaTotal.toString()) ?? 0;
      }
      final metaCount =
          rawData['total_items'] ?? rawData['meta']?['total_items'];
      _serverItemCount = metaCount != null
          ? (int.tryParse(metaCount.toString()) ?? data.length)
          : data.length;
    }
  }

  void _parseItemsList(List<dynamic> items) {
    final cachedStocks = <int, int>{
      for (final entry in _lines.entries)
        if (entry.value.product.stock > 0) entry.key: entry.value.product.stock,
    };

    _lines.clear();
    for (final item in items) {
      if (item is Map<String, dynamic>) {
        _parseSingleItem(item, cachedStocks: cachedStocks);
      }
    }
  }

  void _parseSingleItem(
    Map<String, dynamic> item, {
    Map<int, int>? cachedStocks,
  }) {
    final productJson = item['product'];
    if (productJson is! Map<String, dynamic>) return;

    var product = ProductModel.fromApi(productJson);

    final knownStock =
        cachedStocks?[product.id] ?? _lines[product.id]?.product.stock ?? 0;
    if (product.stock <= 0 && knownStock > 0) {
      product = ProductModel(
        id: product.id,
        category: product.category,
        name: product.name,
        slug: product.slug,
        sku: product.sku,
        description: product.description,
        price: product.price,
        stock: knownStock,
        weight: product.weight,
        imageUrl: product.imageUrl,
        isActive: product.isActive,
      );
    }

    final qty = int.tryParse(item['quantity'].toString()) ?? 1;
    final itemId = int.tryParse(item['id'].toString());

    final sub = double.tryParse(
          (item['subtotal'] ?? item['sub_total'] ?? item['total_price'] ?? '0')
              .toString(),
        ) ??
        0;

    _lines[product.id] = CartLine(
      itemId: itemId,
      product: product,
      quantity: qty,
      subtotal: sub,
    );
  }
}