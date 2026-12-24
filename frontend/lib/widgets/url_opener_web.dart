import 'dart:html' as html;

class UrlOpener {
  static void open(String url) {
    html.window.open(url, '_blank');
  }
}
