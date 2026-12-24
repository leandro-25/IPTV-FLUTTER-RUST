import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../data/models/movie.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});
  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab;
  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFilmes = _tab.index == 0;
    return Shell(
      title: 'Catálogo sob demanda',
      selectedRail: 3,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.surfaceLow,
                borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
                border: Border.all(color: AppTheme.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TabBtn(
                    icon: Icons.movie_rounded,
                    label: 'Filmes',
                    selected: isFilmes,
                    onTap: () => _tab.animateTo(0),
                  ),
                  const SizedBox(width: 4),
                  _TabBtn(
                    icon: Icons.tv_rounded,
                    label: 'Séries',
                    selected: !isFilmes,
                    onTap: () => _tab.animateTo(1),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: const [_MovieGrid(isSeries: false), _MovieGrid(isSeries: true)],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBtn extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabBtn({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  State<_TabBtn> createState() => _TabBtnState();
}

class _TabBtnState extends State<_TabBtn> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    final fg = sel ? AppTheme.onPrimary : AppTheme.muted;
    return FocusableActionDetector(
      onShowFocusHighlight: (v) => setState(() => _focused = v),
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
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: sel ? AppTheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              border: Border.all(color: _focused ? AppTheme.primary : Colors.transparent, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 16, color: sel ? AppTheme.onPrimary : (_focused ? AppTheme.primary : AppTheme.muted)),
                const SizedBox(width: 8),
                Text(widget.label, style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MovieGrid extends ConsumerStatefulWidget {
  final bool isSeries;
  const _MovieGrid({required this.isSeries});
  @override
  ConsumerState<_MovieGrid> createState() => _MovieGridState();
}

class _MovieGridState extends ConsumerState<_MovieGrid> {
  final List<Movie> _items = [];
  final TextEditingController _searchCtrl = TextEditingController();
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadPage(1);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPage(int page, {bool append = false}) async {
    if (append) {
      setState(() => _loadingMore = true);
    } else {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final repo = ref.read(channelRepositoryProvider);
      List<Movie> res;
      if (_query.trim().isEmpty) {
        res = widget.isSeries
            ? await repo.fetchSeries(page: page)
            : await repo.fetchMovies(page: page);
      } else {
        res = await repo.fetchSearch(
          q: _query.trim(),
          type: widget.isSeries ? 'series' : 'filmes',
          page: page,
        );
      }
      if (!mounted) return;
      setState(() {
        if (append) {
          _items.addAll(res);
        } else {
          _items
            ..clear()
            ..addAll(res);
        }
        _page = page;
        _hasMore = res.isNotEmpty;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Erro: $e';
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  void _submitSearch(String v) {
    setState(() {
      _query = v;
      _items.clear();
      _page = 1;
      _hasMore = true;
    });
    _loadPage(1);
  }

  void _open(Movie m) {
    if (m.isSeries) {
      context.push('/series?url=${Uri.encodeComponent(m.url)}&title=${Uri.encodeComponent(m.title)}');
    } else {
      context.push('/movie?id=${Uri.encodeComponent(m.id)}&title=${Uri.encodeComponent(m.title)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: SizedBox(
            width: 320,
            height: 38,
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: AppTheme.text, fontSize: 13),
              decoration: InputDecoration(
                hintText: widget.isSeries ? 'Buscar séries...' : 'Buscar filmes...',
                prefixIcon: const Icon(Icons.search, size: 18),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16, color: AppTheme.muted),
                        onPressed: () {
                          _searchCtrl.clear();
                          _submitSearch('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onSubmitted: _submitSearch,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
              : _error != null
                  ? Center(child: Text(_error!, style: const TextStyle(color: AppTheme.muted)))
                  : _items.isEmpty
                      ? const EmptyState(icon: Icons.movie_rounded, title: 'Nenhum item encontrado')
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                          children: [
                            _CatalogHero(movie: _items.first, onPlay: () => _open(_items.first)),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text('Lançamentos e recomendados',
                                      style: TextStyle(
                                          color: AppTheme.text, fontSize: 20, fontWeight: FontWeight.w600)),
                                ),
                                Text('${_items.length} títulos',
                                    style: const TextStyle(
                                        color: AppTheme.muted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        fontFeatures: [FontFeature.tabularFigures()])),
                              ],
                            ),
                            const SizedBox(height: 14),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 5,
                                childAspectRatio: 0.64,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                              ),
                              itemCount: _items.length,
                              itemBuilder: (context, i) =>
                                  _MovieCard(movie: _items[i], onTap: () => _open(_items[i])),
                            ),
                            if (_hasMore && _items.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 20),
                                child: Center(
                                  child: _loadingMore
                                      ? const CircularProgressIndicator(color: AppTheme.primary)
                                      : SinalButton(
                                          label: 'Carregar mais',
                                          onTap: () => _loadPage(_page + 1, append: true),
                                        ),
                                ),
                              ),
                          ],
                        ),
        ),
      ],
    );
  }
}

class _CatalogHero extends StatelessWidget {
  final Movie movie;
  final VoidCallback onPlay;
  const _CatalogHero({required this.movie, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 260),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (movie.poster != null)
            Positioned.fill(
              child: Image.network(movie.poster!, fit: BoxFit.cover, alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.bg, const Color(0xD90F1014), Colors.transparent],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SinalBadge(
                          text: movie.isSeries ? 'SÉRIE' : 'FILME',
                          color: AppTheme.secondary,
                          border: true,
                        ),
                        const SizedBox(width: 10),
                        const Text('Catálogo sob demanda',
                            style: TextStyle(
                                color: AppTheme.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                fontFeatures: [FontFeature.tabularFigures()])),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(movie.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.text, fontSize: 34, fontWeight: FontWeight.w600, height: 1.18)),
                    const SizedBox(height: 8),
                    const Text('Escolha um título do catálogo ou continue navegando pelos lançamentos.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppTheme.muted, fontSize: 14, height: 1.43)),
                    const SizedBox(height: 14),
                    SinalButton(
                      icon: Icons.play_arrow_rounded,
                      label: 'Assistir agora',
                      primary: true,
                      onTap: onPlay,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MovieCard extends StatelessWidget {
  final Movie movie;
  final VoidCallback onTap;
  const _MovieCard({required this.movie, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FocusCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: AppTheme.surfaceHigh,
                child: movie.poster != null
                    ? Image.network(movie.poster!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.movie_rounded, color: AppTheme.outlineVariant, size: 40)))
                    : const Center(child: Icon(Icons.movie_rounded, color: AppTheme.outlineVariant, size: 40)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500, height: 1.38)),
                  const SizedBox(height: 2),
                  Text(movie.isSeries ? 'Série' : 'Filme',
                      style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.33)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
