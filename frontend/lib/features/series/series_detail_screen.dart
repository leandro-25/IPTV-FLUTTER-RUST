import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class SeriesDetailScreen extends ConsumerStatefulWidget {
  final String url;
  final String? title;
  const SeriesDetailScreen({super.key, required this.url, this.title});

  @override
  ConsumerState<SeriesDetailScreen> createState() => _SeriesDetailScreenState();
}

class _SeriesDetailScreenState extends ConsumerState<SeriesDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;
  int _season = 1;
  String _audio = 'Dublado';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(channelRepositoryProvider).fetchSeriesDetail(
            url: widget.url,
            season: _season,
            audio: _audio,
          );
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
        final cs = data['currentSeason'];
        if (cs is int) _season = cs;
        final ca = data['currentAudio'];
        if (ca is String && ca.isNotEmpty) _audio = ca;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Erro: $e';
        _loading = false;
      });
    }
  }

  void _changeSeason(int s) {
    setState(() => _season = s);
    _load();
  }

  void _changeAudio(String a) {
    setState(() => _audio = a);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final title = (data?['title']?.toString() ?? widget.title ?? 'Série');
    final poster = data?['poster']?.toString();
    final synopsis = data?['synopsis']?.toString() ?? '';
    final seasons = (data?['seasons'] as List?)?.cast<int>() ?? <int>[];
    final episodes = (data?['episodes'] as List?)?.cast<Map<String, dynamic>>() ?? <Map<String, dynamic>>[];
    return Shell(
      title: title,
      subtitle: 'Série',
      selectedRail: 3,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppTheme.muted)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 170,
                          height: 255,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceHigh,
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            border: Border.all(color: AppTheme.outlineVariant),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: poster != null
                              ? Image.network(poster, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                      child: Icon(Icons.tv_rounded, color: AppTheme.outlineVariant, size: 40)))
                              : const Center(child: Icon(Icons.tv_rounded, color: AppTheme.outlineVariant, size: 40)),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: const TextStyle(
                                      color: AppTheme.text, fontSize: 34, fontWeight: FontWeight.w600, height: 1.18)),
                              const SizedBox(height: 8),
                              if (synopsis.isNotEmpty) ...[
                                Text(synopsis,
                                    maxLines: 5,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: AppTheme.muted, fontSize: 14, height: 1.43)),
                                const SizedBox(height: 16),
                              ],
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  for (final a in ['Dublado', 'Legendado'])
                                    SinalChip(
                                      label: a,
                                      selected: a == _audio,
                                      onTap: () => _changeAudio(a),
                                    ),
                                  if (seasons.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surfaceHigh,
                                        borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
                                        border: Border.all(color: AppTheme.outlineVariant),
                                      ),
                                      child: DropdownButton<int>(
                                        value: seasons.contains(_season) ? _season : seasons.first,
                                        dropdownColor: AppTheme.surfaceHigh,
                                        style: const TextStyle(color: AppTheme.text, fontSize: 12),
                                        underline: const SizedBox.shrink(),
                                        items: seasons
                                            .map((s) => DropdownMenuItem(value: s, child: Text('Temporada $s')))
                                            .toList(),
                                        onChanged: (v) {
                                          if (v != null && v != _season) _changeSeason(v);
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    SectionHeader(
                      title: 'Episódios',
                      actionLabel: seasons.isEmpty ? null : 'Temporada $_season',
                    ),
                    const SizedBox(height: 12),
                    if (episodes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: EmptyState(icon: Icons.tv_off_rounded, title: 'Nenhum episódio'),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          childAspectRatio: 2.3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: episodes.length,
                        itemBuilder: (context, i) {
                          final e = episodes[i];
                          final epTitle = e['title']?.toString() ?? '';
                          final epNum = e['number']?.toString() ?? '';
                          final epId = e['id']?.toString() ?? '';
                          return FocusCard(
                            onTap: () => context.push(
                                '/movie?id=${Uri.encodeComponent(epId)}&title=${Uri.encodeComponent(epTitle)}&seriesUrl=${Uri.encodeComponent(widget.url)}&season=$_season&audio=${Uri.encodeComponent(_audio)}'),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('EP ${epNum.padLeft(2, '0')}',
                                    style: const TextStyle(
                                        color: AppTheme.live, fontSize: 12, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 4),
                                Text(epTitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
    );
  }
}
