import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../data/models/channel.dart';
import '../../widgets/logo_image.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class GuideScreen extends ConsumerStatefulWidget {
  const GuideScreen({super.key});
  @override
  ConsumerState<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends ConsumerState<GuideScreen> {
  String _query = '';
  String _category = 'Todos';
  Channel? _selected;

  String _time(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final channelsAsync = ref.watch(channelsProvider);
    return channelsAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: Text('Erro: $e', style: const TextStyle(color: AppTheme.muted))),
      ),
      data: (channels) {
        final favs = ref.watch(favoritesProvider);
        final categories = <String>['Todos'];
        for (final c in channels) {
          if (!categories.contains(c.primaryGroup)) categories.add(c.primaryGroup);
        }
        final visibleCategories = categories.take(8).toList();
        if (!visibleCategories.contains(_category)) _category = 'Todos';

        final filtered = channels.where((ch) {
          if (_category != 'Todos' && ch.primaryGroup != _category) return false;
          if (_query.isNotEmpty && !ch.name.toLowerCase().contains(_query.toLowerCase())) return false;
          return true;
        }).toList();

        final selected = filtered.firstWhere(
          (c) => c.id == _selected?.id,
          orElse: () => filtered.isNotEmpty ? filtered.first : const Channel(id: '', name: '', url: ''),
        );
        final hasSelected = filtered.isNotEmpty && selected.id.isNotEmpty;
        if (hasSelected && selected.id != _selected?.id) _selected = selected;
        final isFav = hasSelected && favs.contains(selected.id);

        final now = DateTime.now();
        final slot = Duration(minutes: 30);

        return Shell(
          title: 'Canais ao vivo',
          subtitle: '${filtered.length} disponíveis',
          selectedRail: 2,
          body: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          for (final cat in visibleCategories)
                            SinalChip(
                              label: cat,
                              selected: cat == _category,
                              onTap: () => setState(() => _category = cat),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 240,
                      height: 38,
                      child: TextField(
                        style: const TextStyle(color: AppTheme.text, fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'Buscar canal...',
                          prefixIcon: Icon(Icons.search, size: 18),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (hasSelected)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      border: Border.all(color: AppTheme.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceLowest,
                                  border: Border.all(color: AppTheme.outlineVariant),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: LogoImage(
                                        url: selected.logo,
                                        fit: BoxFit.contain,
                                        fallback: Center(
                                          child: Icon(Icons.live_tv_rounded,
                                              size: 64, color: AppTheme.outlineVariant),
                                        ),
                                      ),
                                    ),
                                    const Positioned(top: 10, left: 10, child: LiveBadge()),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    (filtered.indexOf(selected) + 1).toString().padLeft(3, '0'),
                                    style: const TextStyle(
                                        color: AppTheme.primary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        fontFeatures: [FontFeature.tabularFigures()]),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(selected.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: AppTheme.text, fontSize: 18, fontWeight: FontWeight.w600)),
                                  ),
                                  const SizedBox(width: 10),
                                  const SinalBadge(text: '4K UHD', color: AppTheme.secondary, border: true),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(selected.primaryGroup,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: AppTheme.text, fontSize: 24, fontWeight: FontWeight.w600, height: 1.25)),
                              const SizedBox(height: 6),
                              Text(
                                'Transmissão ao vivo de ${selected.name}. Abra em tela cheia ou escolha outro canal no guia abaixo.',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppTheme.muted, fontSize: 14, height: 1.43),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Agora ${_time(now)} – ${_time(now.add(slot))} • Sinal ao vivo',
                                style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: [FontFeature.tabularFigures()]),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SinalButton(
                                icon: Icons.fullscreen_rounded,
                                label: 'Abrir tela cheia',
                                primary: true,
                                onTap: () => context.push('/player', extra: selected),
                              ),
                              const SizedBox(height: 10),
                              SinalButton(
                                icon: isFav ? Icons.bookmark_added_rounded : Icons.bookmark_add_outlined,
                                label: isFav ? 'Nos favoritos' : 'Favoritar canal',
                                onTap: () => ref.read(favoritesProvider.notifier).toggle(selected.id),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceLow,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      border: Border.all(color: AppTheme.outlineVariant),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg - 1),
                      child: Column(
                        children: [
                          Container(
                            height: 44,
                            decoration: const BoxDecoration(
                              color: AppTheme.surfaceLowest,
                              border: Border(bottom: BorderSide(color: AppTheme.outlineVariant)),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  flex: 3,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 16),
                                    child: Text('Canal',
                                        style: TextStyle(
                                            color: AppTheme.muted, fontSize: 12, fontWeight: FontWeight.w500)),
                                  ),
                                ),
                                Expanded(
                                  flex: 9,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(_time(now),
                                                  style: const TextStyle(
                                                      color: AppTheme.primary,
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w500,
                                                      fontFeatures: [FontFeature.tabularFigures()])),
                                              const Text('Agora',
                                                  style: TextStyle(
                                                      color: AppTheme.primary,
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w500)),
                                            ],
                                          ),
                                        ),
                                      ),
                                      for (final m in [30, 60, 90])
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                            child: Text(_time(now.add(Duration(minutes: m))),
                                                style: const TextStyle(
                                                    color: AppTheme.muted,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                    fontFeatures: [FontFeature.tabularFigures()])),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: filtered.isEmpty
                                ? const EmptyState(
                                    icon: Icons.tv_off_rounded, title: 'Nenhum canal encontrado')
                                : ListView.separated(
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, __) =>
                                        const Divider(height: 1, color: AppTheme.outlineVariant),
                                    itemBuilder: (context, i) {
                                      final ch = filtered[i];
                                      final isSel = ch.id == selected.id;
                                      return _EpgRow(
                                        index: i + 1,
                                        channel: ch,
                                        selected: isSel,
                                        now: now,
                                        onSelect: () => setState(() => _selected = ch),
                                        onPlay: () {
                                          setState(() => _selected = ch);
                                          context.push('/player', extra: ch);
                                        },
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EpgRow extends StatefulWidget {
  final int index;
  final Channel channel;
  final bool selected;
  final DateTime now;
  final VoidCallback onSelect;
  final VoidCallback onPlay;
  const _EpgRow({
    required this.index,
    required this.channel,
    required this.selected,
    required this.now,
    required this.onSelect,
    required this.onPlay,
  });

  @override
  State<_EpgRow> createState() => _EpgRowState();
}

class _EpgRowState extends State<_EpgRow> {
  bool _focused = false;

  String _t(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final now = widget.now;
    return FocusableActionDetector(
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onSelect();
          return null;
        }),
      },
      child: GestureDetector(
        onTap: widget.onSelect,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 68,
          color: _focused ? AppTheme.surfaceHigh : Colors.transparent,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  height: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: widget.selected ? AppTheme.surface : Colors.transparent,
                    border: const Border(right: BorderSide(color: AppTheme.outlineVariant)),
                  ),
                  child: Row(
                    children: [
                      Text(
                        widget.index.toString().padLeft(3, '0'),
                        style: TextStyle(
                          color: widget.selected ? AppTheme.primary : AppTheme.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(widget.channel.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500)),
                      ),
                      const SizedBox(width: 8),
                      const Text('4K',
                          style: TextStyle(
                              color: AppTheme.secondary, fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 9,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: FocusCard(
                          selected: widget.selected,
                          color: AppTheme.surface,
                          onTap: widget.onPlay,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ao vivo: ${widget.channel.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 2),
                              Text(
                                '${_t(now)} – ${_t(now.add(const Duration(minutes: 30)))} • Ao vivo',
                                style: TextStyle(
                                  color: widget.selected ? AppTheme.primary : AppTheme.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: FocusCard(
                          color: AppTheme.surface,
                          onTap: widget.onPlay,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('A seguir',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      TextStyle(color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 2),
                              Text(
                                '${_t(now.add(const Duration(minutes: 30)))} – ${_t(now.add(const Duration(minutes: 60)))}',
                                style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: [FontFeature.tabularFigures()]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
