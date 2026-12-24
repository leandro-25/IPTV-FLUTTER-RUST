import 'package:flutter/material.dart';
import '../data/models/channel.dart';
import 'focusable_card.dart';

class ChannelCarousel extends StatefulWidget {
  final String title;
  final List<Channel> channels;
  final void Function(Channel) onChannelTap;
  final bool autofocusFirst;

  const ChannelCarousel({
    super.key,
    required this.title,
    required this.channels,
    required this.onChannelTap,
    this.autofocusFirst = false,
  });

  @override
  State<ChannelCarousel> createState() => _ChannelCarouselState();
}

class _ChannelCarouselState extends State<ChannelCarousel> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.channels.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            child: Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            height: 140,
            child: FocusTraversalGroup(
              child: ListView.builder(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: widget.channels.length,
                itemBuilder: (context, index) {
                  final ch = widget.channels[index];
                  return ChannelCard(
                    channel: ch,
                    autofocus: widget.autofocusFirst && index == 0,
                    onTap: () => widget.onChannelTap(ch),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
