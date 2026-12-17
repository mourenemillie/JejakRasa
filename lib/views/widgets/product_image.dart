import 'package:flutter/material.dart';

import '../../theme.dart';
import 'network_image_view.dart';

/// Mengembalikan warna pastel dari palet brief berdasarkan indeks atau ID.
Color pastelColorFor(int seed) =>
    AppColors.categoryPastels[seed.abs() % AppColors.categoryPastels.length];

/// Memilih ikon bertema dessert/minuman berdasarkan nama atau slug kategori.
IconData categoryIconFor(String nameOrSlug) {
  final lower = nameOrSlug.toLowerCase();
  if (lower.contains('cake') || lower.contains('kue')) {
    return Icons.cake_rounded;
  }
  if (lower.contains('cookie') || lower.contains('macaron')) {
    return Icons.cookie_rounded;
  }
  if (lower.contains('drink') ||
      lower.contains('minum') ||
      lower.contains('latte') ||
      lower.contains('tea') ||
      lower.contains('cloud')) {
    return Icons.local_cafe_rounded;
  }
  if (lower.contains('pastry') || lower.contains('donut')) {
    return Icons.bakery_dining_rounded;
  }
  if (lower.contains('pudding') ||
      lower.contains('ice') ||
      lower.contains('cold')) {
    return Icons.icecream_rounded;
  }
  if (lower.contains('paket') || lower.contains('hamper')) {
    return Icons.card_giftcard_rounded;
  }
  return Icons.restaurant_menu_rounded;
}

/// Menampilkan foto produk/kategori dengan aman.
/// Jika URL null, gagal dimuat, atau berformat `.svg`, tampilkan ilustrasi pastel lucu.
class PastelNetworkImage extends StatelessWidget {
  final String? imageUrl;
  final bool isRenderable;
  final int colorSeed;
  final IconData fallbackIcon;
  final String? fallbackAsset;
  final double iconSize;
  final BorderRadius borderRadius;
  final BoxFit fit;

  const PastelNetworkImage({
    super.key,
    required this.imageUrl,
    required this.isRenderable,
    this.colorSeed = 0,
    this.fallbackIcon = Icons.cake_outlined,
    this.fallbackAsset = 'assets/logo rootie.png',
    this.iconSize = 42,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final bg = pastelColorFor(colorSeed).withValues(alpha: 0.55);

    Widget fallback() => Container(
      decoration: BoxDecoration(color: bg, borderRadius: borderRadius),
      alignment: Alignment.center,
      child: fallbackAsset != null
          ? Padding(
              padding: EdgeInsets.all(iconSize * 0.25),
              child: Image.asset(
                fallbackAsset!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    Icon(fallbackIcon, size: iconSize, color: AppColors.primary),
              ),
            )
          : Icon(fallbackIcon, size: iconSize, color: AppColors.primary),
    );

    if (!isRenderable || imageUrl == null || imageUrl!.isEmpty) {
      return fallback();
    }

    return NetworkImageView(
      imageUrl: imageUrl!,
      fit: fit,
      borderRadius: borderRadius,
      placeholderBuilder: () => Container(
        decoration: BoxDecoration(color: bg, borderRadius: borderRadius),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      fallbackBuilder: fallback,
    );
  }
}
