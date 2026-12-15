/// Model kategori produk dari endpoint `/categories` dan `/categories/{id}`.
class CategoryModel {
  static const String storageBaseUrl = 'https://mola.forloop.my.id/storage';

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? imageUrl;
  final bool isActive;
  final int? productsCount;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.imageUrl,
    this.isActive = true,
    this.productsCount,
  });

  static String? _str(dynamic v) {
    final t = v?.toString().trim();
    if (t == null || t.isEmpty || t == 'null') return null;
    return t;
  }

  static int? _intOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  static bool parseBool(dynamic v, [bool fallback = true]) {
    if (v == null) return fallback;
    if (v is bool) return v;
    if (v is num) return v != 0;
    final lower = v.toString().trim().toLowerCase();
    if (lower == '1' || lower == 'true') return true;
    if (lower == '0' || lower == 'false') return false;
    return fallback;
  }

  static String? resolveImageUrl(dynamic rawUrl, dynamic rawPath) {
    for (final candidate in [_str(rawUrl), _str(rawPath)]) {
      if (candidate == null) continue;
      if (candidate.startsWith('http://mola.forloop.my.id')) {
        return candidate.replaceFirst('http://', 'https://');
      }
      if (candidate.startsWith('http://') || candidate.startsWith('https://')) {
        return candidate;
      }
      if (candidate.startsWith('/storage/')) {
        return 'https://mola.forloop.my.id$candidate';
      }
      if (candidate.startsWith('storage/')) {
        return 'https://mola.forloop.my.id/$candidate';
      }
      final clean = candidate.replaceFirst(RegExp(r'^/+'), '');
      return '$storageBaseUrl/$clean';
    }
    return null;
  }

  bool get hasRenderableImage =>
      imageUrl != null && !imageUrl!.toLowerCase().endsWith('.svg');

  factory CategoryModel.fromApi(Map<String, dynamic> json) {
    return CategoryModel(
      id: _intOrNull(json['id']) ?? 0,
      name: _str(json['name']) ?? 'Kategori',
      slug: _str(json['slug']) ?? '',
      description: _str(json['description']),
      imageUrl: resolveImageUrl(json['image_url'], json['image']),
      isActive: parseBool(json['is_active']),
      productsCount: _intOrNull(json['products_count']),
    );
  }
}
