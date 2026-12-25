import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/embed_player.dart';
import 'hls_web_player.dart';
import '../../widgets/url_opener.dart';
import '../../widgets/shell.dart';

class MoviePlayerScreen extends ConsumerStatefulWidget {
  final String id;
  final String? title;
  final String? seriesUrl;
  final int? season;
  final String? audio;
  const MoviePlayerScreen({
    super.key,
    required this.id,
    this.title,
    this.seriesUrl,
    this.season,
    this.audio,
  });

  @override
  ConsumerState<MoviePlayerScreen> createState() => _MoviePlayerScreenState();
}

class _MoviePlayerScreenState extends ConsumerState<MoviePlayerScreen> {
  final List<Map<String, String>> _servers = [];
  int _selectedIndex = 0;
  String? _error;
  bool _loading = true;
  String? _directUrl;
  bool _extracting = false;
  int _requestId = 0;

  // Current episode
  late String _episodeId;
  String? _episodeTitle;

  // Series context
  String? _seriesUrl;
  int _season = 1;
  String _audio = 'Dublado';
  List<int> _seasons = [];
  List<Map<String, dynamic>> _episodes = [];
  int _episodeIndex = -1;
  bool _seriesMode = false;
  bool _loadingSeries = false;

  bool get _isSeries => _seriesMode && _seriesUrl != null;

  @override
  void initState() {
    super.initState();
    _episodeId = widget.id;
    _episodeTitle = widget.title;
    _seriesUrl = widget.seriesUrl;
    _seriesMode = _seriesUrl != null;
    _season = widget.season ?? 1;
    _audio = widget.audio ?? 'Dublado';
    if (_seriesMode) _loadSeriesDetail();
    _load();
  }

  Future<void> _loadSeriesDetail() async {
    if (_seriesUrl == null) return;
    setState(() => _loadingSeries = true);
    try {
      final data = await ref.read(channelRepositoryProvider).fetchSeriesDetail(
            url: _seriesUrl!,
            season: _season,
            audio: _audio,
          );
      if (!mounted) return;
      setState(() {
        _seasons = (data['seasons'] as List?)?.cast<int>() ?? <int>[];
        _episodes = (data['episodes'] as List?)?.cast<Map<String, dynamic>>() ?? <Map<String, dynamic>>[];
        final cs = data['currentSeason'];
        if (cs is int) _season = cs;
        final ca = data['currentAudio'];
        if (ca is String && ca.isNotEmpty) _audio = ca;
        _episodeIndex = _episodes.indexWhere((e) => e['id']?.toString() == _episodeId);
        _loadingSeries = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingSeries = false);
    }
  }

  Future<void> _load() async {
    final myId = ++_requestId;
    _servers.clear();
    try {
      final data = await ref.read(channelRepositoryProvider).fetchPlayerData(_episodeId);
      if (_requestId != myId) return;
      final players = (data['players'] as List).cast<Map<String, dynamic>>();
      final audio = (data['current_audio'] ?? 'Dublado').toString();
      final serversStr = audio.toLowerCase().contains('leg')
          ? (data['servers_leg'] ?? '').toString()
          : (data['servers_dub'] ?? '').toString();
      final serverMap = <String, String>{};
      for (final part in serversStr.split('&')) {
        final kv = part.split('=');
        if (kv.length == 2) serverMap[kv[0]] = kv[1];
      }
      final labelToKey = {
        'Byse': 'byse',
        'DoodStream': 'doodstream',
        'MixDrop': 'mixdrop',
        'Streamtape': 'streamtape',
      };
      for (final p in players) {
        if (_requestId != myId) return;
        final key = labelToKey[p['label']];
        if (key == null) continue;
        final val = serverMap[key];
        if (val != null && val != 'hide' && val.isNotEmpty) {
          _servers.add({'label': p['label'].toString(), 'url': '${p['url']}$val'});
        }
      }
      if (_servers.isEmpty) {
        setState(() { _error = 'Nenhum servidor disponível'; _loading = false; });
        return;
      }
      final mixIdx = _servers.indexWhere((s) => (s['label'] ?? '').toLowerCase().contains('mixdrop'));
      if (mixIdx >= 0) _selectedIndex = mixIdx;
      setState(() { _loading = false; });
      _tryExtract(myId: myId);
    } catch (e) {
      if (_requestId != myId) return;
      setState(() { _error = 'Erro: $e'; _loading = false; });
    }
  }

  Future<void> _tryExtract({int? myId}) async {
    if (_servers.isEmpty) return;
    final url = _servers[_selectedIndex]['url']!;
    if (!url.contains('mxdrop')) {
      if (myId != null && _requestId != myId) return;
      setState(() { _directUrl = null; });
      return;
    }
    if (myId != null && _requestId != myId) return;
    setState(() { _extracting = true; _directUrl = null; });
    try {
      final repo = ref.read(channelRepositoryProvider);
      final direct = await repo.extractVideoUrl(url);
      if (myId != null && _requestId != myId) return;
      if (mounted) setState(() { _directUrl = direct; _extracting = false; });
    } catch (_) {
      if (myId != null && _requestId != myId) return;
      if (mounted) setState(() { _extracting = false; });
    }
  }

  void _selectServer(int i) {
    final myId = ++_requestId;
    setState(() {
      _selectedIndex = i;
      _directUrl = null;
    });
    if (_requestId != myId) return;
    _tryExtract(myId: myId);
  }

  Future<void> _playEpisode(Map<String, dynamic> ep) async {
    final id = ep['id']?.toString() ?? '';
    final title = ep['title']?.toString();
    setState(() {
      _episodeId = id;
      _episodeTitle = title;
      _servers.clear();
      _directUrl = null;
      _error = null;
      _loading = true;
      _extracting = false;
      _episodeIndex = _episodes.indexWhere((e) => e['id']?.toString() == id);
    });
    await _load();
  }

  Future<void> _changeSeason(int s, {bool playLast = false}) async {
    setState(() { _season = s; });
    await _loadSeriesDetail();
    if (!mounted || _episodes.isEmpty) return;
    final idx = playLast ? _episodes.length - 1 : 0;
    await _playEpisode(_episodes[idx]);
  }

  Future<void> _changeAudio(String a) async {
    setState(() { _audio = a; });
    await _loadSeriesDetail();
    if (!mounted || _episodes.isEmpty) return;
    // keep current episode if present in new audio list, else first
    final idx = _episodes.indexWhere((e) => e['id']?.toString() == _episodeId);
    if (idx >= 0) {
      await _playEpisode(_episodes[idx]);
    } else {
      await _playEpisode(_episodes.first);
    }
  }

  void _nextEpisode() {
    if (!_isSeries || _episodes.isEmpty) return;
    final next = _episodeIndex + 1;
    if (next >= 0 && next < _episodes.length) {
      _playEpisode(_episodes[next]);
    } else {
      // next season
      final si = _seasons.indexOf(_season);
      if (si >= 0 && si + 1 < _seasons.length) {
        _changeSeason(_seasons[si + 1]);
      }
    }
  }

  void _prevEpisode() {
    if (!_isSeries || _episodes.isEmpty) return;
    final prev = _episodeIndex - 1;
    if (prev >= 0) {
      _playEpisode(_episodes[prev]);
    } else {
      final si = _seasons.indexOf(_season);
      if (si > 0) {
        _changeSeason(_seasons[si - 1], playLast: true);
      }
    }
  }

  void _openEpisodeMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceLow,
      isScrollControlled: true,
      builder: (ctx) {
        String q = '';
        return StatefulBuilder(builder: (ctx, setSt) {
          final items = q.isEmpty
              ? _episodes
              : _episodes.where((e) => (e['title']?.toString() ?? '').toLowerCase().contains(q.toLowerCase()) || (e['number']?.toString() ?? '').contains(q)).toList();
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.list, color: AppTheme.accent),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Episódios - Temporada $_season', style: const TextStyle(color: AppTheme.text, fontSize: 18, fontWeight: FontWeight.bold))),
                      IconButton(icon: const Icon(Icons.close, color: AppTheme.text), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: TextField(
                    style: const TextStyle(color: AppTheme.text),
                    decoration: const InputDecoration(
                      hintText: 'Pesquisar episódio...',
                      prefixIcon: Icon(Icons.search, size: 18),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onChanged: (v) => setSt(() => q = v),
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? const Center(child: Text('Nenhum episódio', style: TextStyle(color: AppTheme.muted)))
                      : ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (_, i) {
                            final e = items[i];
                            final isCurrent = e['id']?.toString() == _episodeId;
                            return ListTile(
                              selected: isCurrent,
                              selectedTileColor: AppTheme.surfaceHigh,
                              leading: Text('Ep. ${e['number']}', style: TextStyle(color: isCurrent ? AppTheme.primary : AppTheme.muted, fontWeight: FontWeight.w600)),
                              title: Text(e['title']?.toString() ?? '', style: TextStyle(color: isCurrent ? AppTheme.primary : AppTheme.text)),
                              trailing: isCurrent ? const Icon(Icons.play_circle_fill_rounded, color: AppTheme.primary) : null,
                              onTap: () {
                                Navigator.pop(ctx);
                                _playEpisode(e);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Shell(
      title: _episodeTitle ?? widget.title ?? 'Player',
      subtitle: 'Catálogo',
      selectedRail: 3,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppTheme.muted)))
              : Column(
                  children: [
                    Expanded(
                      child: _servers.isEmpty
                          ? const Center(child: Text('Sem URL', style: TextStyle(color: AppTheme.muted)))
                          : _extracting
                              ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
                              : (_directUrl != null
                                  ? HlsWebPlayer(
                                      url: _directUrl!,
                                      controls: true,
                                      autoplay: true,
                                    )
                                  : EmbedPlayer(url: _servers[_selectedIndex]['url']!)),
                    ),
                    // Series navigation bar
                    if (_isSeries)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.center,
                          children: [
                            ActionChip(
                              label: const Text('◀ Anterior'),
                              onPressed: _prevEpisode,
                              backgroundColor: AppTheme.surfaceLow,
                              labelStyle: const TextStyle(color: AppTheme.text, fontSize: 12),
                            ),
                            Wrap(
                              spacing: 4,
                              children: ['Dublado', 'Legendado'].map((a) {
                                final sel = a == _audio;
                                return ChoiceChip(
                                  label: Text(a),
                                  selected: sel,
                                  onSelected: (_) => _changeAudio(a),
                                  selectedColor: AppTheme.primary,
                                  backgroundColor: AppTheme.surfaceHigh,
                                  labelStyle: TextStyle(color: sel ? AppTheme.onPrimary : AppTheme.text, fontSize: 11),
                                );
                              }).toList(),
                            ),
                            if (_seasons.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(color: AppTheme.surfaceLow, borderRadius: BorderRadius.circular(8)),
                                child: DropdownButton<int>(
                                  value: _seasons.contains(_season) ? _season : (_seasons.isNotEmpty ? _seasons.first : _season),
                                  dropdownColor: AppTheme.surfaceLow,
                                  style: const TextStyle(color: AppTheme.text, fontSize: 12),
                                  underline: const SizedBox.shrink(),
                                  items: _seasons.map((s) => DropdownMenuItem(value: s, child: Text('Temporada $s'))).toList(),
                                  onChanged: (v) { if (v != null && v != _season) _changeSeason(v); },
                                ),
                              ),
                            ActionChip(
                              label: const Text('Próximo ▶'),
                              onPressed: _nextEpisode,
                              backgroundColor: AppTheme.surfaceLow,
                              labelStyle: const TextStyle(color: AppTheme.text, fontSize: 12),
                            ),
                            ActionChip(
                              label: const Text('Episódios'),
                              onPressed: _openEpisodeMenu,
                              backgroundColor: AppTheme.surfaceLow,
                              labelStyle: const TextStyle(color: AppTheme.text, fontSize: 12),
                            ),
                            if (_loadingSeries)
                              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent)),
                          ],
                        ),
                      ),
                    // Server chips
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (int i = 0; i < _servers.length; i++)
                            ChoiceChip(
                              label: Text(_servers[i]['label']!),
                              selected: i == _selectedIndex,
                              onSelected: (_) => _selectServer(i),
                              selectedColor: AppTheme.primary,
                              backgroundColor: AppTheme.surfaceHigh,
                              labelStyle: TextStyle(
                                  color: i == _selectedIndex ? AppTheme.onPrimary : AppTheme.text, fontSize: 12),
                            ),
                          ActionChip(
                            label: const Text('Abrir em nova aba'),
                            onPressed: () {
                              final url = _servers[_selectedIndex]['url']!;
                              UrlOpener.open(url);
                            },
                            backgroundColor: AppTheme.surfaceLow,
                            labelStyle: const TextStyle(color: AppTheme.text, fontSize: 12),
                          ),
                          if (_directUrl != null)
                            ActionChip(
                              label: const Text('Abrir MP4 direto'),
                              onPressed: () => UrlOpener.open(_directUrl!),
                              backgroundColor: AppTheme.surfaceLow,
                              labelStyle: const TextStyle(color: AppTheme.text, fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}