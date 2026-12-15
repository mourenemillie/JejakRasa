import 'package:flutter_test/flutter_test.dart';
import 'package:jejak_rasa/config/app_config.dart';
import 'package:jejak_rasa/models/product_model.dart';
import 'package:jejak_rasa/services/api_service.dart';
import 'package:jejak_rasa/viewmodels/cart_viewmodel.dart';

void main() {
  const product = ProductModel(
    id: 1,
    name: 'Strawberry Cake',
    slug: 'strawberry-cake',
    price: 25000,
    stock: 3,
  );

  test('combines quantities and calculates total', () {
    final cart = CartViewModel();

    expect(cart.addProduct(product, 2), isTrue);
    expect(cart.addProduct(product), isTrue);
    expect(cart.itemCount, 3);
    expect(cart.total, 75000);
  });

  test('rejects quantities beyond stock and unavailable products', () {
    final cart = CartViewModel();

    expect(cart.addProduct(product, 4), isFalse);
    expect(cart.itemCount, 0);
    expect(cart.addProduct(product, 3), isTrue);
    expect(cart.addProduct(product), isFalse);
  });

  test('configures the API key header for requests', () {
    expect(
      ApiService.instance.dio.options.headers['api-key'],
      AppConfig.apiKey,
    );
    expect(AppConfig.apiKey, 'moL@-2026');
  });
}
