import 'package:flutter/material.dart';
import '../core/theme.dart';

class SideRail extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const SideRail({super.key, required this.selectedIndex, required this.onSelect});

  static const _items = [
    (Icons.search, 'Busca'),
    (Icons.home_rounded, 'Início'),
    (Icons.tv_rounded, 'TV ao vivo'),
    (Icons.movie_rounded, 'Filmes'),
    (Icons.video_library_rounded, 'Séries'),
    (Icons.bookmark_rounded, 'Minha lista'),
    (Icons.download_rounded, 'Downloads'),
    (Icons.grid_view_rounded, 'Categorias'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceLowest,
        border: Border(right: BorderSide(color: AppTheme.outlineVariant)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          _RailButton(
            icon: Icons.live_tv_rounded,
            tooltip: 'SinalPlay Início',
            selected: false,
            brand: true,
            onTap: () => onSelect(1),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: _items.length,
              itemBuilder: (context, i) => _RailButton(
                icon: _items[i].$1,
                tooltip: _items[i].$2,
                selected: i == selectedIndex,
                onTap: () => onSelect(i),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.only(top: 16, bottom: 20),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppTheme.outlineVariant)),
            ),
            child: Column(
              children: [
                _RailButton(
                  icon: Icons.settings_rounded,
                  tooltip: 'Ajustes',
                  selected: false,
                  onTap: () => onSelect(7),
                ),
                const SizedBox(height: 12),
                Tooltip(
                  message: 'Perfil: Sala Principal',
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
                    ),
                    child: const Text('SP',
                        style: TextStyle(
                            color: Color(0xFF131313), fontSize: 14, fontWeight: FontWeight.w600, height: 1.2)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RailButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final bool brand;
  final VoidCallback onTap;
  const _RailButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    this.brand = false,
    required this.onTap,
  });

  @override
  State<_RailButton> createState() => _RailButtonState();
}

class _RailButtonState extends State<_RailButton> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected;
    final bg = widget.brand
        ? AppTheme.live
        : (active
            ? AppTheme.surfaceHigh
            : (_hovered ? AppTheme.surface : Colors.transparent));
    final iconColor = widget.brand
        ? Colors.white
        : (active || _focused ? AppTheme.primary : AppTheme.muted);
    final size = widget.brand ? 44.0 : 48.0;
    return Padding(
      padding: EdgeInsets.only(bottom: widget.brand ? 0 : 12),
      child: Tooltip(
        message: widget.tooltip,
        child: FocusableActionDetector(
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          onShowHoverHighlight: (v) => setState(() => _hovered = v),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
              widget.onTap();
              return null;
            }),
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: widget.onTap,
              child: SizedBox(
                width: 64,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(widget.brand ? AppTheme.radiusDefault : AppTheme.radiusMd),
                        border: Border.all(
                          color: _focused || active ? AppTheme.primary : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(widget.icon, color: iconColor, size: 20),
                    ),
                    if (active)
                      Positioned(
                        left: 0,
                        top: 8,
                        bottom: 8,
                        child: Container(
                          width: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.live,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
