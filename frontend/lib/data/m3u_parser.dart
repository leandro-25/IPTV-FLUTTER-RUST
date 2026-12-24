import 'models/channel.dart';

class M3uParser {
  static List<Channel> parse(String content) {
    final lines = content.split(RegExp(r'\r?\n'));
    final channels = <Channel>[];
    int i = 0;
    // skip header
    while (i < lines.length && !lines[i].trim().startsWith('#EXTINF')) {
      i++;
    }
    while (i < lines.length) {
      final line = lines[i].trim();
      if (line.startsWith('#EXTINF')) {
        final attrs = _parseAttrs(line);
        // name is after last comma
        final commaIdx = line.lastIndexOf(',');
        final name = commaIdx >= 0 ? line.substring(commaIdx + 1).trim() : 'Canal';
        // collect EXT-VLCOPT / extra lines until url
        i++;
        final extras = <String, String>{...attrs};
        String? url;
        while (i < lines.length) {
          final l = lines[i].trim();
          if (l.isEmpty) {
            i++;
            continue;
          }
          if (l.startsWith('#EXTVLCOPT:')) {
            final opt = l.substring('#EXTVLCOPT:'.length);
            final eq = opt.indexOf('=');
            if (eq > 0) {
              extras[opt.substring(0, eq).trim()] = opt.substring(eq + 1).trim();
            }
            i++;
            continue;
          }
          if (l.startsWith('#')) {
            i++;
            continue;
          }
          url = l;
          i++;
          break;
        }
        if (url != null && url.isNotEmpty) {
          final id = attrs['tvg-id'] ?? name;
          final logo = attrs['tvg-logo'];
          final groupStr = attrs['group-title'] ?? '';
          final groups = groupStr
              .split(';')
              .map((g) => g.trim())
              .where((g) => g.isNotEmpty)
              .toList();
          channels.add(Channel(
            id: id,
            name: name,
            logo: (logo != null && logo.isNotEmpty) ? logo : null,
            groups: groups,
            url: url,
            extras: extras,
          ));
        }
      } else {
        i++;
      }
    }
    return channels;
  }

  static Map<String, String> _parseAttrs(String line) {
    final result = <String, String>{};
    // match key="value" or key=value (no spaces)
    final re = RegExp(r'(\w[\w-]*)\s*=\s*"([^"]*)"');
    for (final m in re.allMatches(line)) {
      result[m.group(1)!] = m.group(2)!;
    }
    // also handle unquoted
    final re2 = RegExp(r'(\w[\w-]*)\s*=\s*([^\s,]+)');
    for (final m in re2.allMatches(line)) {
      final k = m.group(1)!;
      if (!result.containsKey(k)) {
        result[k] = m.group(2)!;
      }
    }
    return result;
  }
}
