import 'package:flutter/material.dart';

class EmbedPlayer extends StatelessWidget {
  final String url;
  final bool sandbox;
  const EmbedPlayer({super.key, required this.url, this.sandbox = true});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text('Player disponível apenas no navegador. URL: $url',
          style: const TextStyle(color: Colors.white70)),
    );
  }
}
