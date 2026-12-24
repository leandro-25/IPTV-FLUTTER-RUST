import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/models/channel.dart';
import 'data/models/movie.dart';
import 'data/channel_repository.dart';

final channelRepositoryProvider = Provider<ChannelRepository>((ref) => ChannelRepository());

final channelsProvider = FutureProvider<List<Channel>>((ref) async {
  return ref.read(channelRepositoryProvider).fetchChannels();
});

final channelStatusProvider = FutureProvider<Map<String, String>>((ref) async {
  return ref.read(channelRepositoryProvider).fetchChannelStatus();
});

final moviesProvider = FutureProvider<List<Movie>>((ref) async {
  return ref.read(channelRepositoryProvider).fetchMovies();
});

final seriesProvider = FutureProvider<List<Movie>>((ref) async {
  return ref.read(channelRepositoryProvider).fetchSeries();
});

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, Set<String>>((ref) {
  return FavoritesNotifier(ref.read(channelRepositoryProvider));
});

final downloadsProvider =
    StateNotifierProvider<DownloadsNotifier, Set<String>>((ref) {
  return DownloadsNotifier(ref.read(channelRepositoryProvider));
});

class FavoritesNotifier extends StateNotifier<Set<String>> {
  FavoritesNotifier(this._repo) : super(<String>{}) {
    _load();
  }
  final ChannelRepository _repo;

  Future<void> _load() async {
    state = await _repo.loadFavorites();
  }

  Future<void> toggle(String id) async {
    final next = {...state};
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = next;
    await _repo.saveFavorites(next);
  }

  bool isFav(String id) => state.contains(id);
}

class DownloadsNotifier extends StateNotifier<Set<String>> {
  DownloadsNotifier(this._repo) : super(<String>{}) {
    _load();
  }
  final ChannelRepository _repo;

  Future<void> _load() async {
    state = await _repo.loadDownloads();
  }

  Future<void> toggle(String id) async {
    final next = {...state};
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = next;
    await _repo.saveDownloads(next);
  }

  bool isDownloaded(String id) => state.contains(id);
}
