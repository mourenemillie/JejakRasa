import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import '../services/session_service.dart';
import 'base_viewmodel.dart';

enum ProductSortOption {
  defaultOrder('Terbaru'),
  lowestPrice('Termurah'),
  highestPrice('Termahal'),
  availableOnly('Stok Tersedia');

  final String label;
  const ProductSortOption(this.label);
}

class HomeViewModel extends ChangeNotifier with SafeNotifier {
  final CatalogService _catalog = CatalogService.instance;

  String? userName;
  String? userAvatar;
  List<CategoryModel> categories = [];
  List<ProductModel> _rawProducts = [];
  int? selectedCategoryId;
  ProductSortOption sortOption = ProductSortOption.defaultOrder;

  PaginationMeta _pagination = const PaginationMeta(
    currentPage: 1,
    perPage: 10,
    total: 0,
    lastPage: 1,
  );

  bool isLoading = false;
  bool isLoadingMore = false;
  String? errorMessage;

  bool get hasMore => _pagination.hasMore;

  List<ProductModel> get products {
    final list = List<ProductModel>.from(_rawProducts);
    switch (sortOption) {
      case ProductSortOption.defaultOrder:
        return list;
      case ProductSortOption.lowestPrice:
        list.sort((a, b) => a.price.compareTo(b.price));
        return list;
      case ProductSortOption.highestPrice:
        list.sort((a, b) => b.price.compareTo(a.price));
        return list;
      case ProductSortOption.availableOnly:
        return list.where((p) => p.isAvailable).toList();
    }
  }

  ///Highlights untuk kartu "Rekomendasi Hari Ini" di home
  ProductModel? get featuredProduct {
    final available = _rawProducts.where((p) => p.isAvailable).toList();
    if (available.isNotEmpty) return available.first;
    return _rawProducts.isNotEmpty ? _rawProducts.first : null;
  }

  String? _customerGreetingName(UserModel? user) {
    final shortName = user?.name.trim();
    if (shortName != null && shortName.isNotEmpty) return shortName;
    final full = user?.fullName?.trim();
    if (full != null && full.isNotEmpty) return full;
    return null;
  }

  Future<void> loadInitial() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final user = await SessionService.getUser();
    userName = _customerGreetingName(user);
    userAvatar = user?.avatar;

    try {
      categories = await _catalog.fetchCategories();
      await _loadProductsPage(page: 1, reset: true);
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> refreshUserGreeting() async {
    final user = await SessionService.getUser();
    userName = _customerGreetingName(user);
    userAvatar = user?.avatar;
    notifyListeners();
  }

  Future<void> selectCategory(int? categoryId) async {
    if (selectedCategoryId == categoryId) return;
    selectedCategoryId = categoryId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _loadProductsPage(page: 1, reset: true);
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoading = false;
    notifyListeners();
  }

  void setSortOption(ProductSortOption option) {
    if (sortOption == option) return;
    sortOption = option;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoading || isLoadingMore || !hasMore) return;
    isLoadingMore = true;
    notifyListeners();

    try {
      await _loadProductsPage(page: _pagination.currentPage + 1, reset: false);
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoadingMore = false;
    notifyListeners();
  }

  Future<void> _loadProductsPage({
    required int page,
    required bool reset,
  }) async {
    if (selectedCategoryId != null) {
      final result = await _catalog.fetchProductsByCategory(
        selectedCategoryId!,
        page: page,
      );
      _pagination = result.pagination;
      _rawProducts = reset
          ? result.products
          : [..._rawProducts, ...result.products];
      return;
    }

    final result = await _catalog.fetchProducts(
      page: page,
      search: AppConfig.skuPrefix,
    );
    _pagination = result.pagination;
    _rawProducts = reset
        ? result.products
        : [..._rawProducts, ...result.products];
  }
}
