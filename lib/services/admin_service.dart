import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import 'api_service.dart';

class AdminService {
  AdminService._();
  static final AdminService instance = AdminService._();

  Future<List<CategoryModel>> fetchCategories() async {
    final result = <CategoryModel>[];
    var page = 1;
    while (true) {
      final res = await ApiService.instance.dio.get(
        '/categories',
        queryParameters: {'page': page, 'per_page': 50},
      );
      final root = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : <String, dynamic>{};
      final data = root['data'];
      if (data is List) {
        result.addAll(
          data
              .whereType<Map>()
              .map((e) => CategoryModel.fromApi(Map<String, dynamic>.from(e)))
              .where(
                (c) =>
                    c.slug.toLowerCase().startsWith(AppConfig.categoryPrefix),
              ),
        );
      }
      final pagination = root['pagination'] is Map
          ? Map<String, dynamic>.from(root['pagination'] as Map)
          : null;
      final lastPage = pagination == null
          ? 1
          : int.tryParse(pagination['last_page']?.toString() ?? '1') ?? 1;
      if (page >= lastPage) break;
      page++;
    }
    return result;
  }

  Future<List<ProductModel>> fetchProducts() async {
    final result = <ProductModel>[];
    var page = 1;
    while (true) {
      final res = await ApiService.instance.dio.get(
        '/products',
        queryParameters: {'page': page, 'per_page': 50},
      );
      final root = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : <String, dynamic>{};
      final data = root['data'];
      if (data is List) {
        result.addAll(
          data
              .whereType<Map>()
              .map((e) => ProductModel.fromApi(Map<String, dynamic>.from(e)))
              .where(
                (p) =>
                    p.sku?.toUpperCase().startsWith(AppConfig.skuPrefix) ??
                    false,
              ),
        );
      }
      final pagination = root['pagination'] is Map
          ? Map<String, dynamic>.from(root['pagination'] as Map)
          : null;
      final lastPage = pagination == null
          ? 1
          : int.tryParse(pagination['last_page']?.toString() ?? '1') ?? 1;
      if (page >= lastPage) break;
      page++;
    }
    return result;
  }

  Future<CategoryModel> createCategory({
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    final res = await ApiService.instance.dio.post(
      '/categories',
      data: {
        'name': name,
        'slug': slug,
        'description': ?description,
        'is_active': isActive,
      },
    );
    return _categoryFromResponse(res.data);
  }

  Future<CategoryModel> updateCategory(
    int id, {
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    final res = await ApiService.instance.dio.put(
      '/categories/$id',
      data: {
        'name': name,
        'slug': slug,
        'description': ?description,
        'is_active': isActive,
      },
    );
    return _categoryFromResponse(res.data);
  }

  Future<void> deleteCategory(int id) =>
      ApiService.instance.dio.delete('/categories/$id');

  Future<ProductModel> createProduct({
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
    final trimmedDesc = description?.trim();
    final fields = <String, dynamic>{
      'category_id': categoryId,
      'name': name,
      'sku': sku,
      'slug': _slugify('$name-$sku'),
      'price': price,
      'stock': stock,
      'is_active': isActive ? 1 : 0,
      if (trimmedDesc != null && trimmedDesc.isNotEmpty)
        'description': trimmedDesc,
      'weight': ?weight,
    };
    if (imageBytes != null && imageFilename != null) {
      fields['image'] = _buildImagePart(imageBytes, imageFilename);
    }
    final res = await ApiService.instance.dio.post(
      '/products',
      data: FormData.fromMap(fields),
    );
    return _productFromResponse(res.data);
  }

  Future<ProductModel> updateProduct(
    int id, {
    int? categoryId,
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
    final trimmedDesc = description?.trim();
    final fields = <String, dynamic>{
      '_method': 'PUT',
      'category_id': ?categoryId,
      'name': name,
      'sku': sku,
      'slug': _slugify('$name-$sku'),
      'price': price,
      'stock': stock,
      'is_active': isActive ? 1 : 0,
      'description': trimmedDesc ?? '',
      'weight': ?weight,
    };
    if (imageBytes != null && imageFilename != null) {
      fields['image'] = _buildImagePart(imageBytes, imageFilename);
    }
    final res = await ApiService.instance.dio.post(
      '/products/$id',
      data: FormData.fromMap(fields),
    );
    return _productFromResponse(res.data);
  }

  MultipartFile _buildImagePart(List<int> bytes, String filename) {
    final lower = filename.trim().toLowerCase();
    var ext = 'jpg';
    var subtype = 'jpeg';
    if (lower.endsWith('.png')) {
      ext = 'png';
      subtype = 'png';
    } else if (lower.endsWith('.webp')) {
      ext = 'webp';
      subtype = 'webp';
    } else if (lower.endsWith('.jpeg')) {
      ext = 'jpeg';
      subtype = 'jpeg';
    }
    return MultipartFile.fromBytes(
      bytes,
      filename: 'product.$ext',
      contentType: DioMediaType('image', subtype),
    );
  }

  Future<void> deleteProduct(int id) =>
      ApiService.instance.dio.delete('/products/$id');

  CategoryModel _categoryFromResponse(dynamic raw) {
    final root = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    return CategoryModel.fromApi(data);
  }

  ProductModel _productFromResponse(dynamic raw) {
    final root = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    return ProductModel.fromApi(data);
  }

  String _slugify(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}
