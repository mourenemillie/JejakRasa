import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/admin_service.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import 'base_viewmodel.dart';

class AdminViewModel extends ChangeNotifier with SafeNotifier {
  final _admin = AdminService.instance;
  String? adminName;
  String? adminAvatar;
  List<ProductModel> products = [];
  List<CategoryModel> categories = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    final user = await SessionService.getUser();
    final shortName = user?.name.trim();
    adminName = (shortName != null && shortName.isNotEmpty)
        ? shortName
        : user?.fullName;
    adminAvatar = user?.avatar;
    try {
      final results = await Future.wait([
        _admin.fetchProducts(),
        _admin.fetchCategories(),
      ]);
      products = results[0] as List<ProductModel>;
      categories = results[1] as List<CategoryModel>;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> refreshAdminGreeting() async {
    final user = await SessionService.getUser();
    final shortName = user?.name.trim();
    adminName = (shortName != null && shortName.isNotEmpty)
        ? shortName
        : user?.fullName;
    adminAvatar = user?.avatar;
    notifyListeners();
  }

  Future<bool> saveCategory({
    int? id,
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    try {
      if (id == null) {
        await _admin.createCategory(
          name: name,
          slug: slug,
          description: description,
          isActive: isActive,
        );
      } else {
        await _admin.updateCategory(
          id,
          name: name,
          slug: slug,
          description: description,
          isActive: isActive,
        );
      }
      await load();
      return true;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCategory(int id) async {
    try {
      await _admin.deleteCategory(id);
      await load();
      return true;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveProduct({
    int? id,
    required int categoryId,
    required String name,
    required String sku,
    required double price,
    required int stock,
    String? description,
    double? weight,
    bool isActive = true,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    try {
      if (id == null) {
        await _admin.createProduct(
          categoryId: categoryId,
          name: name,
          sku: sku,
          price: price,
          stock: stock,
          description: description,
          weight: weight,
          isActive: isActive,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
        );
      } else {
        await _admin.updateProduct(
          id,
          categoryId: categoryId,
          name: name,
          sku: sku,
          price: price,
          stock: stock,
          description: description,
          weight: weight,
          isActive: isActive,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
        );
      }
      await load();
      return true;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(int id) async {
    try {
      await _admin.deleteProduct(id);
      await load();
      return true;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }
}
