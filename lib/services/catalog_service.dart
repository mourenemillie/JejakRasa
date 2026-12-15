import '../models/category_model.dart';
import '../models/product_model.dart';
import '../config/app_config.dart';
import 'api_service.dart';

/// - GET /categories
/// - GET /categories/{id}
/// - GET /products
/// - GET /products/{id}
/// - GET /products/search
/// - GET /products/category/{id}
class CatalogService {
  CatalogService._();
  static final CatalogService instance = CatalogService._();

  static bool isAllowedCategory(CategoryModel? category) =>
      category != null &&
      category.slug.toLowerCase().startsWith(AppConfig.categoryPrefix);

  static bool isAllowedProduct(ProductModel product) =>
      (product.sku?.toUpperCase().startsWith(AppConfig.skuPrefix) ?? false);

  /// GET /categories
  Future<List<CategoryModel>> fetchCategories({
    int page = 1,
    int perPage = 50,
  }) async {
    final categories = <CategoryModel>[];
    var currentPage = page;
    while (true) {
      final res = await ApiService.instance.dio.get(
        '/categories',
        queryParameters: {'page': currentPage, 'per_page': perPage},
      );
      final list = _extractList(res.data);
      categories.addAll(
        list
            .map(
              (e) => CategoryModel.fromApi(Map<String, dynamic>.from(e as Map)),
            )
            .where((c) => c.isActive && isAllowedCategory(c)),
      );
      final pagination = _paginationFrom(res.data);
      if (currentPage >= pagination.lastPage) break;
      currentPage++;
    }
    return categories;
  }

  /// GET /categories/{id}
  Future<CategoryModel> fetchCategoryDetail(int id) async {
    final res = await ApiService.instance.dio.get('/categories/$id');
    final root = _asMap(res.data);
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    return CategoryModel.fromApi(data);
  }

  /// GET /products (filter category_id, search, pagination)
  Future<ProductPageResult> fetchProducts({
    int page = 1,
    int perPage = 10,
    int? categoryId,
    String? search,
  }) async {
    final query = <String, dynamic>{'page': page, 'per_page': perPage};
    if (categoryId != null) query['category_id'] = categoryId;
    final trimmed = search?.trim();
    if (trimmed != null && trimmed.isNotEmpty) query['search'] = trimmed;

    final res = await ApiService.instance.dio.get(
      '/products',
      queryParameters: query,
    );
    return _parseProductPage(res.data);
  }

  /// GET /products/category/{id}
  Future<ProductPageResult> fetchProductsByCategory(
    int categoryId, {
    int page = 1,
    int perPage = 10,
  }) async {
    final res = await ApiService.instance.dio.get(
      '/products/category/$categoryId',
      queryParameters: {'page': page, 'per_page': perPage},
    );
    return _parseProductPage(res.data);
  }

  /// GET /products/search?keyword=...
  Future<ProductPageResult> searchProducts(
    String keyword, {
    int page = 1,
    int perPage = 10,
  }) async {
    final res = await ApiService.instance.dio.get(
      '/products/search',
      queryParameters: {
        'keyword': keyword.trim(),
        'page': page,
        'per_page': perPage,
      },
    );
    return _parseProductPage(res.data);
  }

  /// GET /products/{id}
  Future<ProductModel> fetchProductDetail(int id) async {
    final res = await ApiService.instance.dio.get('/products/$id');
    final root = _asMap(res.data);
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    return ProductModel.fromApi(data);
  }

  ProductPageResult _parseProductPage(
    dynamic raw, {
    bool filterAllowedCategories = true,
  }) {
    final root = _asMap(raw);
    final items = _extractList(raw)
        .map((e) => ProductModel.fromApi(Map<String, dynamic>.from(e as Map)))
        .where(
          (p) =>
              p.isActive &&
              (!filterAllowedCategories ||
                  (isAllowedProduct(p) &&
                      (p.category == null || isAllowedCategory(p.category)))),
        )
        .toList();

    final paginationMap = root['pagination'] is Map
        ? Map<String, dynamic>.from(root['pagination'] as Map)
        : null;
    final categoryMap = root['category'] is Map
        ? Map<String, dynamic>.from(root['category'] as Map)
        : null;

    return ProductPageResult(
      products: items,
      pagination: PaginationMeta.fromApi(paginationMap),
      category: categoryMap != null ? CategoryModel.fromApi(categoryMap) : null,
    );
  }

  static Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

  static List<dynamic> _extractList(dynamic raw) {
    final root = _asMap(raw);
    final data = root['data'];
    return data is List ? data : const [];
  }

  PaginationMeta _paginationFrom(dynamic raw) {
    final root = _asMap(raw);
    final pagination = root['pagination'] is Map
        ? Map<String, dynamic>.from(root['pagination'] as Map)
        : root;
    return PaginationMeta.fromApi(pagination);
  }
}
