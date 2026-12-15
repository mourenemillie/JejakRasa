import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

int _nextViewId = 0;

Widget buildPlatformNetworkImage({
  required String imageUrl,
  required BoxFit fit,
  required BorderRadius borderRadius,
  required Widget Function() placeholderBuilder,
  required Widget Function() fallbackBuilder,
}) {
  return _WebHtmlNetworkImage(
    key: ValueKey(imageUrl),
    imageUrl: imageUrl,
    fit: fit,
    borderRadius: borderRadius,
    placeholderBuilder: placeholderBuilder,
    fallbackBuilder: fallbackBuilder,
  );
}

class _WebHtmlNetworkImage extends StatefulWidget {
  final String imageUrl;
  final BoxFit fit;
  final BorderRadius borderRadius;
  final Widget Function() placeholderBuilder;
  final Widget Function() fallbackBuilder;

  const _WebHtmlNetworkImage({
    super.key,
    required this.imageUrl,
    required this.fit,
    required this.borderRadius,
    required this.placeholderBuilder,
    required this.fallbackBuilder,
  });

  @override
  State<_WebHtmlNetworkImage> createState() => _WebHtmlNetworkImageState();
}

class _WebHtmlNetworkImageState extends State<_WebHtmlNetworkImage> {
  late final String _viewType;
  bool _isLoaded = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _viewType = 'jejak-rasa-img-${_nextViewId++}';
    final url = widget.imageUrl;
    final objectFit = widget.fit == BoxFit.contain ? 'contain' : 'cover';
    final radiusPx = widget.borderRadius.topLeft.x;

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final img = web.HTMLImageElement()
        ..src = url
        ..alt = ''
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.display = 'block'
        ..style.objectFit = objectFit
        ..style.pointerEvents = 'none'
        ..style.borderRadius = '${radiusPx}px';

      img.onLoad.listen((_) {
        if (mounted && !_isLoaded) {
          setState(() => _isLoaded = true);
        }
      });
      img.onError.listen((_) {
        if (mounted && !_hasError) {
          setState(() => _hasError = true);
        }
      });
      return img;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return widget.fallbackBuilder();
    }

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!_isLoaded) widget.placeholderBuilder(),
          IgnorePointer(child: HtmlElementView(viewType: _viewType)),
        ],
      ),
    );
  }
}
