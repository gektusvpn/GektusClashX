import 'string.dart';

/// Only the dashboard reads this format. The legacy announce header can also
/// carry a device-limit message, which has its own handling during import.
class Announcement {
  const Announcement._(this.text, this.title, this.color, this.button,
      {this.aurora = false});

  final String text;
  final String? title;
  final String? color;
  final bool aurora;
  final ({String label, Uri url})? button;

  static Announcement? fromHeaders(Map<String, String> headers) {
    const key = 'gektusclashx-announce';
    if (headers['$key-show']?.trim().toLowerCase() == 'false') return null;
    final text = _read(headers[key]);
    if (text == null) {
      final legacy = decodeProviderText(headers['announce']);
      return legacy == null ? null : Announcement._(legacy, null, null, null);
    }
    final label = _read(headers['$key-button']);
    final url = announcementUrl(headers['$key-button-url']);
    return Announcement._(
      text,
      _read(headers['$key-title']),
      headers['$key-color']?.trim().toLowerCase(),
      label != null && url != null ? (label: label, url: url) : null,
      aurora: headers['$key-animation']?.trim().toLowerCase() == 'aurora',
    );
  }

  static String? _read(String? value) =>
      decodeProviderText(value, allowUnprefixedBase64: false);
}

const _domain =
    r'(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+(?:[a-z]{2,63}|xn--[a-z0-9-]+)';
final _host = RegExp('^$_domain\$', caseSensitive: false);
final _http = RegExp(r'^https?://', caseSensitive: false);

Uri? announcementUrl(String? value) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty || raw.contains(RegExp(r'[\s\\<>\x00-\x1f]'))) return null;
  final uri = Uri.tryParse(_http.hasMatch(raw) ? raw : 'https://$raw');
  if (uri == null ||
      uri.userInfo.isNotEmpty ||
      !_host.hasMatch(uri.host) ||
      uri.port < 1 ||
      uri.port > 65535) {
    return null;
  }
  return uri;
}

typedef AnnouncementRun = ({String text, bool bold, bool italic, Uri? url});

// A deliberately small inline grammar. No HTML, remote media, or custom URI
// schemes. Formatting can surround links and link labels can be emphasized.
final _inline = RegExp(
  r'\[([^\[\]\n]+)\]\(((?:[^()\n]|\([^()\n]*\))*)\)'
  r'|(\*{1,3})([^*\n]+)\3'
  r'|(?<!\w)_([^_\n]+)_(?!\w)'
  r'|(?<![\w@./:-])(?:https?://)?'
  '$_domain'
  r'(?::\d+)?(?:[/?#][^\s<>"«»*]*)?(?![\w@:-])',
  caseSensitive: false,
);

Iterable<AnnouncementRun> announcementRuns(String text,
    {bool bold = false, bool italic = false, int depth = 0}) sync* {
  AnnouncementRun run(String value, [Uri? url]) =>
      (text: value, bold: bold, italic: italic, url: url);
  if (depth >= 3) {
    yield run(text);
    return;
  }
  var cursor = 0;
  for (final match in _inline.allMatches(text)) {
    if (match.start > cursor) yield run(text.substring(cursor, match.start));
    cursor = match.end;
    if (match[1] case final String label) {
      final url = announcementUrl(match[2]);
      if (url == null) {
        yield run(match[0]!);
      } else {
        final emphasis = RegExp(r'^(\*{1,3}|_)(.+)\1$').firstMatch(label);
        final marker = emphasis?[1];
        yield (
          text: emphasis?[2] ?? label,
          bold: bold || (marker?.length ?? 0) >= 2,
          italic: italic || (marker?.length.isOdd ?? false),
          url: url,
        );
      }
    } else if (match[3] != null || match[5] != null) {
      final count = match[3]?.length ?? 1;
      yield* announcementRuns(match[4] ?? match[5]!,
          bold: bold || count >= 2,
          italic: italic || count.isOdd,
          depth: depth + 1);
    } else {
      final raw = match[0]!;
      final link = raw.replaceFirst(RegExp(r"[.,!?:;…'’”)}\]]+$"), '');
      yield run(link, announcementUrl(link));
      if (link.length != raw.length) yield run(raw.substring(link.length));
    }
  }
  if (cursor < text.length) yield run(text.substring(cursor));
}
