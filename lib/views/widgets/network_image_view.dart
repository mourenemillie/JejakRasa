import 'package:flutter/material.dart';

import 'network_image_stub.dart'
    if (dart.library.js_interop) 'network_image_web.dart'
    as impl;

/// Menampilkan gambar jaringan secara lintas platform.
/// Di Flutter Web menggunakan HTML `<img>` via `HtmlElementView` agar tidak
/// terblokir CORS pada static storage server yang belum mengirim header CORS.
class NetworkImageView extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final BorderRadius borderRadius;
  final Widget Function() placeholderBuilder;
  final Widget Function() fallbackBuilder;

  const NetworkImageView({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.borderRadius = BorderRadius.zero,
    required this.placeholderBuilder,
    required this.fallbackBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return impl.buildPlatformNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      borderRadius: borderRadius,
      placeholderBuilder: placeholderBuilder,
      fallbackBuilder: fallbackBuilder,
    );
  }
}
