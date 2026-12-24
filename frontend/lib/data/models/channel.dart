class Channel {
  final String id;
  final String name;
  final String? logo;
  final List<String> groups;
  final String url;
  final Map<String, String> extras; // http-referrer etc.

  const Channel({
    required this.id,
    required this.name,
    this.logo,
    this.groups = const [],
    required this.url,
    this.extras = const {},
  });

  String get primaryGroup => groups.isNotEmpty ? groups.first : 'Outros';

  @override
  bool operator ==(Object other) =>
      other is Channel && other.id == id && other.url == url;

  @override
  int get hashCode => id.hashCode ^ url.hashCode;
}
