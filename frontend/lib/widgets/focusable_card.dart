import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/models/channel.dart';
import 'logo_image.dart';

class ChannelCard extends StatefulWidget {
  final Channel channel;
  final VoidCallback onTap;
  final bool autofocus;
  final double width;
  final double height;

  const ChannelCard({
    super.key,
    required this.channel,
    required this.onTap,
    this.autofocus = false,
    this.width = 180,
    this.height = 110,
  });

  @override
  State<ChannelCard> createState() => _ChannelCardState();
}

class _ChannelCardState extends State<ChannelCard> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = _focused || _hovered;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: FocusableActionDetector(
        autofocus: widget.autofocus,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: widget.width,
              height: widget.height,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: active ? AppTheme.surfaceHigh : AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(
                  color: active ? AppTheme.primary : AppTheme.outlineVariant,
                  width: active ? 2 : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildLogo(),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [AppTheme.surfaceLowest, Colors.transparent],
                        ),
                      ),
                      child: Text(
                        widget.channel.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    final logo = widget.channel.logo;
    if (logo == null) return _fallback();
    return Container(
      color: AppTheme.surfaceHigh,
      padding: const EdgeInsets.all(12),
      child: LogoImage(
        url: logo,
        fit: BoxFit.contain,
        fallback: _fallback(),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      color: AppTheme.surfaceHigh,
      alignment: Alignment.center,
      child: Text(
        widget.channel.name.isNotEmpty ? widget.channel.name.characters.first.toUpperCase() : '?',
        style: const TextStyle(color: AppTheme.muted, fontSize: 32, fontWeight: FontWeight.w700),
      ),
    );
  }
}
