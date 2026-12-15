import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jejak_rasa/models/product_model.dart';
import 'package:jejak_rasa/models/user_model.dart';
import 'package:jejak_rasa/services/session_service.dart';
import 'package:jejak_rasa/theme.dart';
import 'package:jejak_rasa/viewmodels/home_viewmodel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('uses bright pastel pink, Strawberry Rose, and Sage Leaf theme colors', () {
    expect(AppColors.pastelPink, const Color(0xFFFFD1DC));
    expect(AppColors.blushPetal, const Color(0xFFF7C8D3));
    expect(AppColors.sageLeaf, const Color(0xFFABB58A));
    expect(AppColors.primary, const Color(0xFFE87A90));
    expect(AppColors.pastelMint, const Color(0xFFABB58A));
  });

  test('parses product active state and storage image URLs safely', () {
    final pActiveInt = ProductModel.fromApi({
      'id': 1,
      'name': 'Red Velvet',
      'slug': 'red-velvet-rte-01',
      'sku': 'RTE-01',
      'price': '25000',
      'stock': 5,
      'is_active': 1,
      'image': '/storage/products/cake.jpg',
    });
    expect(pActiveInt.isActive, isTrue);
    expect(
      pActiveInt.imageUrl,
      'https://mola.forloop.my.id/storage/products/cake.jpg',
    );

    final pInactiveInt = ProductModel.fromApi({
      'id': 2,
      'name': 'Hidden Cake',
      'slug': 'hidden-cake',
      'sku': 'RTE-02',
      'price': 10000,
      'stock': 2,
      'is_active': 0,
    });
    expect(pInactiveInt.isActive, isFalse);
  });

  test('HomeViewModel greeting prefers customer short name over fullName', () async {
    SharedPreferences.setMockInitialValues({});
    await SessionService.saveUser(
      const UserModel(
        id: 10,
        name: 'Hasna',
        email: 'hasna@example.com',
        fullName: 'Hasna Putri Salsabila Panjang',
      ),
    );

    final vm = HomeViewModel();
    await vm.refreshUserGreeting();
    expect(vm.userName, 'Hasna');
  });
}
