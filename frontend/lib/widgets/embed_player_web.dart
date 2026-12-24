import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

class EmbedPlayer extends StatefulWidget {
  final String url;
  final bool sandbox;
  const EmbedPlayer({super.key, required this.url, this.sandbox = true});

  @override
  State<EmbedPlayer> createState() => _EmbedPlayerState();
}

class _EmbedPlayerState extends State<EmbedPlayer> {
  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'embed-${widget.url.hashCode}-${DateTime.now().microsecondsSinceEpoch}';
    try {
      ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
        final iframe = html.IFrameElement()
          ..src = widget.url
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.border = 'none'
          ..allow = 'autoplay; fullscreen; encrypted-media'
          ..setAttribute('allowfullscreen', 'true')
          ..setAttribute('referrerpolicy', 'no-referrer');
        if (widget.sandbox) {
          // Bloqueia popups/novas abas usados por anúncios agressivos,
          // mantendo apenas o necessário para reproduzir o vídeo.
          // (allow-fullscreen/allow-encrypted-media não são tokens válidos de sandbox)
          iframe.setAttribute('sandbox',
              'allow-scripts allow-same-origin allow-forms allow-presentation');
        }
        return iframe;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
