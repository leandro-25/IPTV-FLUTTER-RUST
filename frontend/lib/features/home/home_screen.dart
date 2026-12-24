import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../data/models/channel.dart';
import '../../data/models/movie.dart';
import '../../widgets/logo_image.dart';
import '../../widgets/shell.dart';
import '../../widgets/ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channelsAsync = ref.watch(channelsProvider);
    return channelsAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(
          child: Text('Erro ao carregar canais.\n$e',
              textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted)),
        ),
      ),
      data: (channels) => _HomeBody(channels: channels),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  final List<Channel> channels;
  const _HomeBody({required this.channels});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featured = channels.isNotEmpty ? channels.first : null;
    final continueList = channels.take(4).toList();
    final liveList = channels.length > 4 ? channels.skip(4).take(8).toList() : channels.take(8).toList();
    final moviesAsync = ref.watch(moviesProvider);

    return Shell(
      title: 'SinalPlay',
      showHeader: false,
      selectedRail: 1,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (featured != null) _Hero(channel: featured, totalChannels: channels.length),
            const SizedBox(height: 32),
            if (continueList.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: SectionHeader(
                  title: 'Continuar assistindo',
                  actionLabel: 'Ver catálogo',
                  onAction: () => context.go('/movies'),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: _ChannelGrid(channels: continueList, progress: true),
              ),
              const SizedBox(height: 32),
            ],
            if (liveList.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: SectionHeader(
                  title: 'Canais ao vivo agora',
                  actionLabel: 'Abrir guia completo (EPG)',
                  onAction: () => context.go('/guide'),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: _ChannelGrid(channels: liveList, liveBadges: true, startIndex: 1),
              ),
              const SizedBox(height: 32),
            ],
            moviesAsync.maybeWhen(
              data: (movies) => movies.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: SectionHeader(
                              title: 'Filmes e séries em alta',
                              actionLabel: 'Ver todos',
                              onAction: () => context.go('/movies'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: _PosterGrid(movies: movies.take(5).toList()),
                          ),
                        ],
                      ),
                    ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends ConsumerWidget {
  final Channel channel;
  final int totalChannels;
  const _Hero({required this.channel, required this.totalChannels});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(favoritesProvider);
    final isFav = favs.contains(channel.id);
    return Container(
      height: 430,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceLowest,
        border: Border(bottom: BorderSide(color: AppTheme.outlineVariant)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF181A22), Color(0xFF0F1014)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          if (channel.logo != null)
            Opacity(
              opacity: 0.22,
              child: LogoImage(url: channel.logo, fit: BoxFit.cover, fallback: const SizedBox.shrink()),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.bg, Color(0xCC0F1014), Colors.transparent],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.bg, Colors.transparent, Color(0x550F1014)],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text('SinalPlay',
                        style: TextStyle(color: AppTheme.text, fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 12),
                    const SinalBadge(text: '4K HDR', color: AppTheme.secondary, border: true),
                    const Spacer(),
                    const Text('Sala Principal', style: TextStyle(color: AppTheme.text, fontSize: 14)),
                    const SizedBox(width: 16),
                    const SinalClock(),
                  ],
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const LiveBadge(),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${channel.primaryGroup} • $totalChannels canais • Transmissão ao vivo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: [FontFeature.tabularFigures()]),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(channel.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppTheme.text,
                              fontSize: 44,
                              fontWeight: FontWeight.w700,
                              height: 1.14,
                              letterSpacing: -0.5)),
                      const SizedBox(height: 12),
                      Text(
                        'Assista ${channel.name} ao vivo${channel.logo != null ? '' : ' na categoria ${channel.primaryGroup}'}. '
                        'Sinal direto em qualidade máxima para a sua TV.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.muted, fontSize: 16, height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          SinalButton(
                            icon: Icons.play_arrow_rounded,
                            label: 'Assistir',
                            primary: true,
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                            onTap: () => context.push('/player', extra: channel),
                          ),
                          SinalButton(
                            icon: isFav ? Icons.check : Icons.add,
                            label: isFav ? 'Na minha lista' : 'Minha lista',
                            onTap: () => ref.read(favoritesProvider.notifier).toggle(channel.id),
                          ),
                          SinalButton(
                            icon: Icons.info_outline,
                            label: 'Detalhes',
                            onTap: () => context.go('/guide'),
                          ),
                        ],
                      ),
                    ],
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

class _ChannelGrid extends StatelessWidget {
  final List<Channel> channels;
  final bool progress;
  final bool liveBadges;
  final int startIndex;
  const _ChannelGrid({
    required this.channels,
    this.progress = false,
    this.liveBadges = false,
    this.startIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: channels.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: 224,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemBuilder: (context, i) {
        final ch = channels[i];
        return FocusCard(
          onTap: () => context.push('/player', extra: ch),
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd - 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    color: AppTheme.surfaceHigh,
                    padding: const EdgeInsets.all(18),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: LogoImage(
                              url: ch.logo,
                              fit: BoxFit.contain,
                              fallback: Center(
                                child: Text(
                                  ch.name.isNotEmpty ? ch.name.characters.first.toUpperCase() : '?',
                                  style: const TextStyle(
                                      color: AppTheme.outline, fontSize: 32, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (liveBadges)
                          const Positioned(
                              top: 0,
                              left: 0,
                              child: LiveBadge(padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2))),
                        const Positioned(
                          top: 0,
                          right: 0,
                          child: SinalBadge(text: '4K', color: AppTheme.secondary, border: true),
                        ),
                        if (progress)
                          Positioned(
                            left: -18,
                            right: -18,
                            bottom: -18,
                            child: Container(
                              height: 4,
                              color: AppTheme.surfaceLowest,
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: 0.6,
                                child: Container(color: AppTheme.live),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        progress
                            ? ch.name
                            : '${(startIndex + i + 1).toString().padLeft(3, '0')} • ${ch.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500, height: 1.38),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        progress ? '${ch.primaryGroup} • Ao vivo' : ch.primaryGroup,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12,
                            height: 1.33,
                            fontFeatures: [FontFeature.tabularFigures()]),
                      ),
                    ],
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

class _PosterGrid extends StatelessWidget {
  final List<Movie> movies;
  const _PosterGrid({required this.movies});

  void _open(BuildContext context, Movie m) {
    if (m.isSeries) {
      context.push('/series?url=${Uri.encodeComponent(m.url)}&title=${Uri.encodeComponent(m.title)}');
    } else {
      context.push('/movie?id=${Uri.encodeComponent(m.id)}&title=${Uri.encodeComponent(m.title)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: movies.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisExtent: 372,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemBuilder: (context, i) {
        final m = movies[i];
        return FocusCard(
          onTap: () => _open(context, m),
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd - 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    color: AppTheme.surfaceHigh,
                    child: m.poster != null
                        ? Image.network(m.poster!, fit: BoxFit.cover,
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
                      Text(m.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppTheme.text, fontSize: 16, fontWeight: FontWeight.w500, height: 1.38)),
                      const SizedBox(height: 2),
                      Text(m.isSeries ? 'Série' : 'Filme',
                          style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                    ],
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
