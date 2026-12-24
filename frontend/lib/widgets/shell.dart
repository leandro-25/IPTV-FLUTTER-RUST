import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import 'side_rail.dart';
import 'ui.dart';

class Shell extends StatefulWidget {
  final String title;
  final String? subtitle;
  final Widget body;
  final int selectedRail;
  final ValueChanged<int>? onRailSelect;
  final bool showHeader;

  const Shell({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.selectedRail = 1,
    this.onRailSelect,
    this.showHeader = true,
  });

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Row(
        children: [
          SideRail(
            selectedIndex: widget.selectedRail,
            onSelect: (i) {
              if (widget.onRailSelect != null) {
                widget.onRailSelect!(i);
              } else {
                _defaultNav(context, i);
              }
            },
          ),
          Expanded(
            child: Container(
              color: AppTheme.bg,
              child: Column(
                children: [
                  if (widget.showHeader)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(widget.title,
                              style: const TextStyle(
                                  color: AppTheme.text, fontSize: 24, fontWeight: FontWeight.w600, height: 1.25)),
                          if (widget.subtitle != null) ...[
                            const SizedBox(width: 12),
                            Text(widget.subtitle!,
                                style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: [FontFeature.tabularFigures()])),
                          ],
                          const Spacer(),
                          const SinalClock(),
                        ],
                      ),
                    ),
                  Expanded(child: widget.body),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _defaultNav(BuildContext context, int i) {
    switch (i) {
      case 0:
        context.go('/search');
        break;
      case 1:
        context.go('/');
        break;
      case 2:
        context.go('/guide');
        break;
      case 3:
      case 4:
        context.go('/movies');
        break;
      case 5:
        context.go('/favorites');
        break;
      case 6:
        context.go('/downloads');
        break;
      case 7:
        context.go('/browse');
        break;
      default:
        break;
    }
  }
}
