import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

final _logoCache = <String, html.ImageElement>{};

class LogoImage extends StatefulWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  const LogoImage({
    super.key,
    this.url,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.fallback = const SizedBox.shrink(),
  });

  @override
  State<LogoImage> createState() => _LogoImageWebState();
}

class _LogoImageWebState extends State<LogoImage> {
  String? _viewType;

  @override
  void initState() {
    super.initState();
    _ensureView();
  }

  @override
  void didUpdateWidget(covariant LogoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url) {
      _ensureView();
    }
  }

  void _ensureView() {
    final url = widget.url;
    if (url == null || url.isEmpty) {
      _viewType = null;
      return;
    }
    final vt = 'logo-img-${url.hashCode}';
    final img = _logoCache.putIfAbsent(url, () {
      final el = html.ImageElement()
        ..src = url
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = _cssFit(widget.fit)
        ..setAttribute('referrerpolicy', 'no-referrer');
      return el;
    });
    try {
      ui_web.platformViewRegistry.registerViewFactory(vt, (int viewId) => img);
    } catch (_) {
      // already registered
    }
    _viewType = vt;
  }

  String _cssFit(BoxFit fit) {
    switch (fit) {
      case BoxFit.cover:
        return 'cover';
      case BoxFit.fill:
        return 'fill';
      case BoxFit.fitWidth:
        return 'contain';
      case BoxFit.fitHeight:
        return 'contain';
      case BoxFit.none:
        return 'none';
      case BoxFit.scaleDown:
        return 'scale-down';
      default:
        return 'contain';
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.url;
    if (url == null || url.isEmpty) return widget.fallback;
    if (_viewType == null) return widget.fallback;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: HtmlElementView(viewType: _viewType!),
    );
  }
}
