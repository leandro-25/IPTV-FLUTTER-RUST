import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models/channel.dart';
import 'models/movie.dart';
import 'm3u_parser.dart';

class ChannelRepository {
  // Backend proxy (Bun) para evitar CORS/ORB no navegador.
  static const _m3uUrl = 'http://127.0.0.1:8787/m3u';
  static const _favKey = 'favorites';
  static const _dlKey = 'downloads';

  Future<List<Channel>> fetchChannels() async {
    final res = await http.get(Uri.parse(_m3uUrl)).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('Falha ao carregar M3U: ${res.statusCode}');
    }
    return M3uParser.parse(res.body);
  }

  Future<Map<String, String>> fetchChannelStatus() async {
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8787/channelStatus')).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return {};
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return data.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  Future<Set<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_favKey) ?? <String>[];
    return raw.toSet();
  }

  Future<void> saveFavorites(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favKey, ids.toList());
  }

  Future<Set<String>> loadDownloads() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_dlKey) ?? <String>[];
    return raw.toSet();
  }

  Future<void> saveDownloads(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dlKey, ids.toList());
  }

  static const _movieBase = 'http://127.0.0.1:8787';

  Future<List<Movie>> fetchMovies({int page = 1}) async {
    final res = await http.get(Uri.parse('$_movieBase/movies?page=$page')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Falha ao carregar filmes');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => Movie(
          id: e['id'].toString(),
          title: e['title'].toString(),
          url: e['url'].toString(),
          poster: e['poster']?.toString(),
          isSeries: false,
        )).toList();
  }

  Future<List<Movie>> fetchSeries({int page = 1}) async {
    final res = await http.get(Uri.parse('$_movieBase/series?page=$page')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Falha ao carregar séries');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => Movie(
          id: e['id'].toString(),
          title: e['title'].toString(),
          url: e['url'].toString(),
          poster: e['poster']?.toString(),
          isSeries: true,
        )).toList();
  }

  Future<List<Movie>> fetchSearch({
    required String q,
    String type = 'todos',
    String genre = '',
    String year = '',
    int page = 1,
    bool isSeriesHint = false,
  }) async {
    final params = <String, String>{
      'q': q,
      'type': type,
      'page': page.toString(),
    };
    if (genre.isNotEmpty) params['genre'] = genre;
    if (year.isNotEmpty) params['year'] = year;
    final uri = Uri.parse('$_movieBase/search').replace(queryParameters: params);
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Falha na busca');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => Movie(
          id: e['id'].toString(),
          title: e['title'].toString(),
          url: e['url'].toString(),
          poster: e['poster']?.toString(),
          isSeries: isSeriesHint || (e['url']?.toString().contains('/series/') ?? false),
        )).toList();
  }

  Future<Map<String, dynamic>> fetchSeriesDetail({
    required String url,
    int season = 1,
    String audio = 'Dublado',
  }) async {
    final uri = Uri.parse('$_movieBase/seriesDetail').replace(queryParameters: {
      'url': url,
      'season': season.toString(),
      'audio': audio,
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Falha seriesDetail');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchPlayerData(String id) async {
    final res = await http.get(Uri.parse('$_movieBase/playerData?id=$id')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Falha playerData');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<String?> extractVideoUrl(String embedUrl) async {
    final res = await http.get(Uri.parse('$_movieBase/extractVideo?url=${Uri.encodeComponent(embedUrl)}')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final direct = data['directUrl']?.toString();
    if (direct == null || direct.isEmpty) return null;
    // Proxy com cookie/referer do embed para evitar 403/CORS.
    return '$_movieBase/videoProxy?url=${Uri.encodeComponent(direct)}';
  }
}
