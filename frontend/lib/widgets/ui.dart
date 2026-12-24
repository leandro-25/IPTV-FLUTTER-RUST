import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// White 2px D-pad focus ring + hover feedback used across SinalPlay screens.
class FocusCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool selected;
  const FocusCard({
    super.key,
    required this.child,
    this.onTap,
    this.color = AppTheme.surface,
    this.radius = AppTheme.radiusMd,
    this.padding,
    this.selected = false,
  });

  @override
  State<FocusCard> createState() => _FocusCardState();
}

class _FocusCardState extends State<FocusCard> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = _focused || _hovered || widget.selected;
    final r = BorderRadius.circular(widget.radius);
    return FocusableActionDetector(
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap?.call();
          return null;
        }),
      },
      child: MouseRegion(
        cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
            padding: widget.padding,
            decoration: BoxDecoration(
              color: active ? AppTheme.surfaceHigh : widget.color,
              borderRadius: r,
              border: Border.all(color: active ? AppTheme.primary : AppTheme.outlineVariant, width: active ? 2 : 1),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class SinalButton extends StatefulWidget {
  final IconData? icon;
  final String label;
  final bool primary;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  const SinalButton({
    super.key,
    this.icon,
    required this.label,
    this.primary = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  });

  @override
  State<SinalButton> createState() => _SinalButtonState();
}

class _SinalButtonState extends State<SinalButton> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = _focused || _hovered;
    final bg = widget.primary
        ? (active ? AppTheme.primaryContainer : AppTheme.primary)
        : (active ? AppTheme.surfaceHighest : AppTheme.surfaceHigh);
    final fg = widget.primary ? AppTheme.onPrimary : AppTheme.text;
    return FocusableActionDetector(
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap?.call();
          return null;
        }),
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            padding: widget.padding,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
              border: Border.all(
                color: _focused ? AppTheme.primary : (widget.primary ? Colors.transparent : AppTheme.outlineVariant),
                width: _focused ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: fg, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(widget.label,
                    style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600, height: 1.2)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SinalBadge extends StatelessWidget {
  final String text;
  final Color? color;
  final Color? background;
  final bool border;
  const SinalBadge({
    super.key,
    required this.text,
    this.color = AppTheme.text,
    this.background = AppTheme.surfaceHighest,
    this.border = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: border ? Border.all(color: AppTheme.outlineVariant) : null,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
          height: 1.17,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class LiveBadge extends StatelessWidget {
  final EdgeInsetsGeometry padding;
  const LiveBadge({super.key, this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 2)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.live,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Dot(),
          SizedBox(width: 6),
          Text('AO VIVO',
              style: TextStyle(
                  color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.3, height: 1.17)),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
    );
  }
}

class SinalChip extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const SinalChip({super.key, required this.label, this.selected = false, this.onTap});

  @override
  State<SinalChip> createState() => _SinalChipState();
}

class _SinalChipState extends State<SinalChip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final bg = selected
        ? AppTheme.primary
        : (_focused ? AppTheme.surfaceHighest : AppTheme.surfaceHigh);
    final fg = selected ? AppTheme.onPrimary : AppTheme.text;
    return FocusableActionDetector(
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap?.call();
          return null;
        }),
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: _focused ? AppTheme.primary : (selected ? Colors.transparent : AppTheme.outlineVariant),
                width: _focused ? 2 : 1,
              ),
            ),
            child: Text(widget.label,
                style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w500, height: 1.33)),
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title,
              style: const TextStyle(color: AppTheme.text, fontSize: 20, fontWeight: FontWeight.w600, height: 1.3)),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.muted,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ).copyWith(foregroundColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.focused) ? AppTheme.primary : AppTheme.muted)),
            child: Text(actionLabel!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          ),
      ],
    );
  }
}

class SinalClock extends StatefulWidget {
  const SinalClock({super.key});

  @override
  State<SinalClock> createState() => _SinalClockState();
}

class _SinalClockState extends State<SinalClock> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
    return Text(
      t,
      style: const TextStyle(
        color: AppTheme.text,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: AppTheme.outlineVariant),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}
