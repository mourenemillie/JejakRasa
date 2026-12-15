import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import 'base_viewmodel.dart';
import 'home_viewmodel.dart';

/// ViewModel untuk layar Hasil Search (`GET /products/search?keyword=...`).
class SearchViewModel extends ChangeNotifier with SafeNotifier {
  final CatalogService _catalog = CatalogService.instance;

  List<CategoryModel> categories = [];
  List<ProductModel> _rawResults = [];
  String lastKeyword = '';
  int? filterCategoryId;
  ProductSortOption sortOption = ProductSortOption.defaultOrder;

  PaginationMeta _pagination = const PaginationMeta(
    currentPage: 1,
    perPage: 10,
    total: 0,
    lastPage: 1,
  );

  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasSearched = false;
  String? errorMessage;

  bool get hasMore => _pagination.hasMore;

  List<ProductModel> get results {
    var list = List<ProductModel>.from(_rawResults);
    if (filterCategoryId != null) {
      list = list.where((p) => p.category?.id == filterCategoryId).toList();
    }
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

  Future<void> init({String? initialKeyword}) async {
    try {
      categories = await _catalog.fetchCategories();
      notifyListeners();
    } catch (_) {
      // Filter kategori opsional; pencarian tetap bisa berjalan.
    }
    if (initialKeyword != null && initialKeyword.trim().isNotEmpty) {
      await search(initialKeyword);
    }
  }

  Future<void> search(String keyword) async {
    final clean = keyword.trim();
    if (clean.isEmpty) {
      hasSearched = false;
      lastKeyword = '';
      _rawResults = [];
      errorMessage = null;
      notifyListeners();
      return;
    }

    lastKeyword = clean;
    hasSearched = true;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final res = await _catalog.searchProducts(clean, page: 1);
      _rawResults = res.products;
      _pagination = res.pagination;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoading || isLoadingMore || !hasMore || lastKeyword.isEmpty) return;
    isLoadingMore = true;
    notifyListeners();

    try {
      final res = await _catalog.searchProducts(
        lastKeyword,
        page: _pagination.currentPage + 1,
      );
      _rawResults = [..._rawResults, ...res.products];
      _pagination = res.pagination;
    } catch (e) {
      errorMessage = ApiService.errorMessage(e);
    }

    isLoadingMore = false;
    notifyListeners();
  }

  void setCategoryFilter(int? categoryId) {
    filterCategoryId = filterCategoryId == categoryId ? null : categoryId;
    notifyListeners();
  }

  void setSortOption(ProductSortOption option) {
    sortOption = option;
    notifyListeners();
  }
}
