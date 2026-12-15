import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import 'base_viewmodel.dart';

/// ViewModel untuk layar Detail Produk (`GET /products/{id}`).
class ProductDetailViewModel extends ChangeNotifier with SafeNotifier {
  final CatalogService _catalog = CatalogService.instance;
  final int productId;

  ProductModel? product;
  List<ProductModel> pairingSuggestions = [];
  int quantity = 1;
  bool isLoading = false;
  String? errorMessage;

  ProductDetailViewModel({
    required this.productId,
    ProductModel? initialProduct,
  }) : product = initialProduct;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final detail = await _catalog.fetchProductDetail(productId);
      product = detail;
      if (detail.stock > 0 && quantity > detail.stock) {
        quantity = detail.stock;
      } else if (detail.stock <= 0) {
        quantity = 1;
      }
      await _loadPairingSuggestions(detail);
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> _loadPairingSuggestions(ProductModel detail) async {
    try {
      final res = detail.category != null
          ? await _catalog.fetchProductsByCategory(
              detail.category!.id,
              perPage: 6,
            )
          : await _catalog.fetchProducts(perPage: 6);
      pairingSuggestions = res.products
          .where((p) => p.id != detail.id && p.isAvailable)
          .take(4)
          .toList();
    } catch (_) {
      pairingSuggestions = [];
    }
  }

  void incrementQty() {
    final maxStock = product?.stock ?? 1;
    if (quantity < maxStock) {
      quantity++;
      notifyListeners();
    }
  }

  void decrementQty() {
    if (quantity > 1) {
      quantity--;
      notifyListeners();
    }
  }
}
