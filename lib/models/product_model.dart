import 'category_model.dart';

/// Metadata pagination dari API `/products`, `/products/search`, dan `/products/category/{id}`.
class PaginationMeta {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  const PaginationMeta({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  bool get hasMore => currentPage < lastPage;

  factory PaginationMeta.fromApi(Map<String, dynamic>? json) {
    if (json == null) {
      return const PaginationMeta(
        currentPage: 1,
        perPage: 10,
        total: 0,
        lastPage: 1,
      );
    }
    int toInt(dynamic v, int fallback) =>
        v is int ? v : (int.tryParse(v?.toString() ?? '') ?? fallback);

    return PaginationMeta(
      currentPage: toInt(json['current_page'], 1),
      perPage: toInt(json['per_page'], 10),
      total: toInt(json['total'], 0),
      lastPage: toInt(json['last_page'], 1),
    );
  }
}

/// Hasil list produk beserta informasi pagination.
class ProductPageResult {
  final List<ProductModel> products;
  final PaginationMeta pagination;
  final CategoryModel? category;

  const ProductPageResult({
    required this.products,
    required this.pagination,
    this.category,
  });
}

/// Model produk dari endpoint `/products`, `/products/{id}`, `/products/search`, `/products/category/{id}`.
class ProductModel {
  final int id;
  final CategoryModel? category;
  final String name;
  final String slug;
  final String? sku;
  final String? description;
  final double price;
  final int stock;
  final double? weight;
  final String? imageUrl;
  final bool isActive;

  const ProductModel({
    required this.id,
    this.category,
    required this.name,
    required this.slug,
    this.sku,
    this.description,
    required this.price,
    required this.stock,
    this.weight,
    this.imageUrl,
    this.isActive = true,
  });

  static String? _str(dynamic v) {
    final t = v?.toString().trim();
    if (t == null || t.isEmpty || t == 'null') return null;
    return t;
  }

  static double _toDouble(dynamic v, [double fallback = 0]) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  bool get isAvailable => isActive && stock > 0;

  bool get hasRenderableImage =>
      imageUrl != null && !imageUrl!.toLowerCase().endsWith('.svg');

  /// Format harga rupiah tanpa bergantung package tambahan: `Rp 35.000`.
  String get formattedPrice {
    final rounded = price.round();
    final digits = rounded.toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return 'Rp $buf';
  }

  /// Format berat dlm gram
  String? get formattedWeight {
    if (weight == null || weight! <= 0) return null;
    final w = weight!;
    if (w % 1 == 0) return '${w.toInt()} g';
    return '${w.toStringAsFixed(1)} g';
  }

  factory ProductModel.fromApi(Map<String, dynamic> json) {
    final catRaw = json['category'];
    return ProductModel(
      id: _toInt(json['id']),
      category: catRaw is Map
          ? CategoryModel.fromApi(Map<String, dynamic>.from(catRaw))
          : null,
      name: _str(json['name']) ?? 'Produk',
      slug: _str(json['slug']) ?? '',
      sku: _str(json['sku']),
      description: _str(json['description']),
      price: _toDouble(json['price']),
      stock: _toInt(json['stock']),
      weight: json['weight'] == null ? null : _toDouble(json['weight']),
      imageUrl: CategoryModel.resolveImageUrl(json['image_url'], json['image']),
      isActive: CategoryModel.parseBool(json['is_active']),
    );
  }
}
