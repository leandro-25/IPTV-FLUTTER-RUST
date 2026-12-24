import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/theme.dart';
import 'features/home/home_screen.dart';
import 'features/guide/guide_screen.dart';
import 'features/search/search_screen.dart';
import 'features/favorites/favorites_screen.dart';
import 'features/movies/movies_screen.dart';
import 'features/series/series_detail_screen.dart';
import 'features/downloads/downloads_screen.dart';
import 'features/browse/browse_screen.dart';
import 'features/live/player_screen.dart';
import 'features/live/movie_player_screen.dart';
import 'data/models/channel.dart';

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/guide', builder: (_, __) => const GuideScreen()),
    GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
    GoRoute(path: '/favorites', builder: (_, __) => const FavoritesScreen()),
    GoRoute(
      path: '/movie',
      builder: (context, state) {
        final id = state.uri.queryParameters['id']!;
        final title = state.uri.queryParameters['title'];
        final seriesUrl = state.uri.queryParameters['seriesUrl'];
        final season = int.tryParse(state.uri.queryParameters['season'] ?? '');
        final audio = state.uri.queryParameters['audio'];
        return MoviePlayerScreen(id: id, title: title, seriesUrl: seriesUrl, season: season, audio: audio);
      },
    ),
    GoRoute(path: '/movies', builder: (_, __) => const MoviesScreen()),
    GoRoute(
      path: '/series',
      builder: (context, state) {
        final url = state.uri.queryParameters['url']!;
        final title = state.uri.queryParameters['title'];
        return SeriesDetailScreen(url: url, title: title);
      },
    ),
    GoRoute(path: '/downloads', builder: (_, __) => const DownloadsScreen()),
    GoRoute(path: '/browse', builder: (_, __) => const BrowseScreen()),
    GoRoute(
      path: '/player',
      builder: (context, state) {
        final ch = state.extra as Channel?;
        final id = state.uri.queryParameters['id'];
        return PlayerScreen(channel: ch, channelId: id);
      },
    ),
  ],
);

class IptvApp extends StatelessWidget {
  const IptvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SinalPlay',
      theme: AppTheme.dark(),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
