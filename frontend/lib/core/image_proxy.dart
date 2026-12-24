// Rewrites remote image URLs through a public image proxy so that hosts
// with hotlink protection (e.g. Imgur) can be displayed in the browser.
// Falls back to the original URL when the proxy is unavailable.
String proxiedImageUrl(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('data:')) return url;
  // Already proxied
  if (url.contains('images.weserv.nl')) return url;
  final encoded = Uri.encodeComponent(url);
  return 'https://images.weserv.nl/?url=$encoded&w=240&h=140&fit=contain&output=webp';
}
