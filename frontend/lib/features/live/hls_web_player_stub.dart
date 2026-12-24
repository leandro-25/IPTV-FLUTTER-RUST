import 'package:flutter/material.dart';

class HlsWebPlayer extends StatelessWidget {
  final String url;
  final bool controls;
  final bool autoplay;
  final VoidCallback? onReady;
  final void Function(String error)? onError;
  const HlsWebPlayer({super.key, required this.url, this.controls = false, this.autoplay = true, this.onReady, this.onError});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
