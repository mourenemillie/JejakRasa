import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../services/api_service.dart';

class CartLine {
  final ProductModel product;
  final int quantity;

  const CartLine({required this.product, required this.quantity});

  double get subtotal => product.price * quantity;
}

class CartViewModel extends ChangeNotifier {
  final Map<int, CartLine> _lines = {};

  List<CartLine> get lines => List.unmodifiable(_lines.values);
  int get itemCount =>
      _lines.values.fold(0, (sum, line) => sum + line.quantity);
  double get total => _lines.values.fold(0, (sum, line) => sum + line.subtotal);

  bool addProduct(ProductModel product, [int quantity = 1]) {
    if (!product.isAvailable || quantity < 1) return false;
    final current = _lines[product.id]?.quantity ?? 0;
    if (current + quantity > product.stock) return false;
    _lines[product.id] = CartLine(
      product: product,
      quantity: current + quantity,
    );
    notifyListeners();
    return true;
  }

  bool setQuantity(int productId, int quantity) {
    final line = _lines[productId];
    if (line == null || quantity < 1 || quantity > line.product.stock) {
      return false;
    }
    _lines[productId] = CartLine(product: line.product, quantity: quantity);
    notifyListeners();
    return true;
  }

  void removeProduct(int productId) {
    if (_lines.remove(productId) != null) notifyListeners();
  }

  Future<void> checkout() async {
    await ApiService.instance.dio.delete('/cart');
    clearLocal();
  }

  void clearLocal() {
    if (_lines.isEmpty) return;
    _lines.clear();
    notifyListeners();
  }
}
