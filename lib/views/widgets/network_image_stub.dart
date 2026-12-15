import 'package:flutter/material.dart';

Widget buildPlatformNetworkImage({
  required String imageUrl,
  required BoxFit fit,
  required BorderRadius borderRadius,
  required Widget Function() placeholderBuilder,
  required Widget Function() fallbackBuilder,
}) {
  return ClipRRect(
    borderRadius: borderRadius,
    child: Image.network(
      imageUrl,
      key: ValueKey(imageUrl),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return placeholderBuilder();
      },
      errorBuilder: (_, _, _) => fallbackBuilder(),
    ),
  );
}
