import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import 'base_viewmodel.dart';

/// ViewModel untuk layar List Kategori (`GET /categories`).
class CategoriesViewModel extends ChangeNotifier with SafeNotifier {
  final CatalogService _catalog = CatalogService.instance;

  List<CategoryModel> categories = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      categories = await _catalog.fetchCategories();
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoading = false;
    notifyListeners();
  }
}

/// ViewModel untuk layar Produk per Kategori (`GET /categories/{id}` & `GET /products/category/{id}`).
class CategoryProductsViewModel extends ChangeNotifier with SafeNotifier {
  final CatalogService _catalog = CatalogService.instance;
  final int categoryId;

  CategoryModel? category;
  List<ProductModel> products = [];
  PaginationMeta _pagination = const PaginationMeta(
    currentPage: 1,
    perPage: 10,
    total: 0,
    lastPage: 1,
  );

  bool isLoading = false;
  bool isLoadingMore = false;
  String? errorMessage;

  CategoryProductsViewModel({
    required this.categoryId,
    CategoryModel? initialCategory,
  }) : category = initialCategory;

  bool get hasMore => _pagination.hasMore;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _catalog.fetchCategoryDetail(categoryId),
        _catalog.fetchProductsByCategory(categoryId, page: 1),
      ]);
      category = results[0] as CategoryModel;
      final pageRes = results[1] as ProductPageResult;
      products = pageRes.products;
      _pagination = pageRes.pagination;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoading || isLoadingMore || !hasMore) return;
    isLoadingMore = true;
    notifyListeners();

    try {
      final pageRes = await _catalog.fetchProductsByCategory(
        categoryId,
        page: _pagination.currentPage + 1,
      );
      products = [...products, ...pageRes.products];
      _pagination = pageRes.pagination;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoadingMore = false;
    notifyListeners();
  }
}
