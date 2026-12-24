class Movie {
  final String id;
  final String title;
  final String url;
  final String? poster;
  final bool isSeries;

  const Movie({
    required this.id,
    required this.title,
    required this.url,
    this.poster,
    this.isSeries = false,
  });
}
