/// A subscription may select only a shared, public build-time endpoint.
class NotifySources {
  NotifySources(String pairs, String hosts)
      : _hosts = hosts.split(',').map((s) => s.trim().toLowerCase()).toSet() {
    for (final pair in pairs.split(';')) {
      final fields = pair.trim().split('|');
      if (fields.length != 2) continue;
      final origin = https(fields.first);
      final feed = https(fields.last);
      if (origin == null ||
          origin.origin != fields.first ||
          feed == null ||
          feed.hasQuery ||
          feed.path.isEmpty ||
          feed.toString() != fields.last) {
        continue;
      }
      (_allowed[origin.origin] ??= {}).add(fields.last);
    }
  }
  static const header = 'gektusclashx-notifications-url';
  static const verified = '_verified-notifications-url';
  static final configured = NotifySources(
    const String.fromEnvironment('GEKTUS_NOTIFY_SOURCES'),
    const String.fromEnvironment('GEKTUS_NOTIFY_ACTION_HOSTS'),
  );

  final _allowed = <String, Set<String>>{};
  final Set<String> _hosts;

  static Uri? https(String raw) {
    if (raw.length > 2048 || raw.contains(RegExp(r'[\x00-\x20\\]'))) {
      return null;
    }
    final u = Uri.tryParse(raw);
    if (u == null ||
        u.scheme != 'https' ||
        u.host.isEmpty ||
        u.userInfo.isNotEmpty ||
        u.hasFragment ||
        !RegExp(r'^[a-z0-9.-]+$').hasMatch(u.host) ||
        !raw.startsWith('https://${u.authority}/') &&
            raw != 'https://${u.authority}') {
      return null;
    }
    return u;
  }

  bool trusts(String url) => _allowed.containsKey(https(url)?.origin);
  bool matches(String url, String? feed) =>
      _allowed[https(url)?.origin]?.contains(feed) ?? false;

  String? resolve(String url, Map<String, String> headers) {
    final feed = headers[header];
    return feed == headers[verified] && matches(url, feed) ? feed : null;
  }

  bool allowsAction(String raw) {
    final url = https(raw);
    return url != null && url.port == 443 && _hosts.contains(url.host);
  }
}
