import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'protocol.dart';

class FeedResponse {
  const FeedResponse(this.status,
      {this.raw, this.etag, this.modified, this.retryAfter});
  final int status;
  final String? raw, etag, modified, retryAfter;
}

Future<FeedResponse> fetchFeed(
    Uri url, Map<String, String> headers, HttpClient client) async {
  final request = await client.getUrl(url);
  request.followRedirects = false;
  headers.forEach(request.headers.set);
  final response = await request.close();
  String? header(String key) {
    final v = response.headers.value(key);
    return v != null && v.length <= 512 ? v : null;
  }

  if (response.statusCode != 200) {
    return FeedResponse(response.statusCode, retryAfter: header('retry-after'));
  }
  final bytes = BytesBuilder(copy: false);
  await for (final part in response) {
    if (part.length + bytes.length > maxFeedBytes) {
      throw const FormatException('Feed too large');
    }
    bytes.add(part);
  }
  return FeedResponse(200,
      raw: utf8.decode(bytes.takeBytes()),
      etag: header('etag'),
      modified: header('last-modified'));
}

Future<Json> readState(File file) async {
  try {
    return jsonDecode(await file.readAsString()) as Json;
  } catch (_) {
    return {};
  }
}

Future<void> writeAtomic(File file, String value) async {
  final temp = File('${file.path}.tmp');
  await temp.writeAsString(value, flush: true);
  await temp.rename(file.path);
}

Future<Directory> notifyDirectory() async =>
    Directory('${(await getApplicationSupportDirectory()).path}/gektus-notify')
        .create(recursive: true);

/// One instance per binding. Only the main app isolate owns desktop sync.
class DesktopFeed {
  DesktopFeed(this.directory, this.url,
      {this.fetch = fetchFeed, DateTime Function()? clock})
      : now = clock ?? DateTime.now;
  final Directory directory;
  final String url;
  final DateTime Function() now;
  final Future<FeedResponse> Function(Uri, Map<String, String>, HttpClient)
      fetch;
  late final String key = digest(url);
  File get _state => File('${directory.path}/$key.json');
  File get _cache => File('${directory.path}/$key.cache');
  HttpClient? _client;
  Future<void>? _request;
  Future<void> _writes = Future.value();
  Json state = {};
  Feed? feed;
  Json get journal => state['journal'] ??= <String, dynamic>{};
  int get next => state['next'] ?? 0;
  bool _closed = false;
  int _epoch = 0;

  Future<void> load() async {
    feed = null;
    state = await readState(_state);
    try {
      final raw = await _cache.readAsString();
      if (digest(raw) == state['hash']) feed = Feed.parse(raw);
    } catch (_) {
      feed = null;
    }
    if (feed == null && state['hash'] != null) state.remove('next');
  }

  Future<void> _save({String? raw, bool requireCommit = false}) {
    final value = jsonEncode(state);
    final write = _writes.then((_) async {
      if (raw != null) await writeAtomic(_cache, raw);
      await writeAtomic(_state, value);
    });
    _writes = write.catchError((Object _) {});
    return requireCommit ? write : _writes;
  }

  Future<List<Notice>> reserve(List<Notice> visible) async {
    if (_closed) return [];
    final fresh = <Notice>[];
    for (final n in visible) {
      final entry = journal[n.id];
      if (entry?['revision'] != n.revision || entry['shown'] == true) continue;
      entry['shown'] = true;
      fresh.add(n);
    }
    if (fresh.isNotEmpty) await _save(requireCommit: true);
    return _closed ? [] : fresh;
  }

  Future<void> mark(Iterable<Notice> items, String field) {
    for (final n in items) {
      if (journal[n.id]?['revision'] == n.revision) journal[n.id][field] = true;
    }
    return _save();
  }

  Future<void> check({bool manual = false, bool event = false}) =>
      _request ??= _check(manual, event).whenComplete(() => _request = null);

  Future<void> _check(bool manual, bool event) async {
    final at = now().millisecondsSinceEpoch;
    final elapsed = at - (state['attempt'] as int? ?? 0);
    final failed = (state['failures'] ?? 0) > 0;
    if (_closed ||
        at < (state['retryAt'] ?? 0) ||
        elapsed >= 0 &&
            (elapsed < (manual ? 5000 : 60000) ||
                !manual && (!event || failed) && at < next)) {
      return;
    }
    final epoch = _epoch;
    state['attempt'] = at;
    await _save();
    if (_closed || epoch != _epoch) return;
    final client = _client = HttpClient()
      ..badCertificateCallback = null
      ..userAgent = 'GektusNotify/1'
      ..connectionTimeout = const Duration(seconds: 5);
    try {
      final headers = <String, String>{};
      if (feed != null) {
        if (state['etag'] != null) {
          headers['If-None-Match'] = state['etag'];
        } else if (state['modified'] != null) {
          headers['If-Modified-Since'] = state['modified'];
        }
      }
      final response = await fetch(Uri.parse(url), headers, client)
          .timeout(const Duration(seconds: 10));
      if (_closed || epoch != _epoch) return;
      final stamp = now().millisecondsSinceEpoch;
      if (response.status == 200) {
        final raw = response.raw!;
        final candidate = Feed.parse(raw);
        final hash = digest(raw);
        final prev = state['version'] ?? 0;
        if (candidate.version < prev ||
            candidate.version == prev && hash != state['hash']) {
          throw const FormatException('Stale notification document');
        }
        final merged = candidate.merge(journal, stamp);
        state.addAll({
          'version': candidate.version,
          'hash': hash,
          'journal': merged,
          'etag': response.etag,
          'modified': response.modified
        });
        feed = candidate;
      } else if (response.status != 304 || headers.isEmpty) {
        if ([429, 503].contains(response.status) &&
            response.retryAfter != null) {
          final raw = response.retryAfter!;
          final seconds = int.tryParse(raw);
          state['retryAt'] = seconds == null
              ? HttpDate.parse(raw).millisecondsSinceEpoch
              : stamp + seconds.clamp(0, 31536000) * 1000;
        }
        throw const HttpException('Feed unavailable');
      }
      state.addAll({
        'last': stamp,
        'next': stamp + 240000 + Random().nextInt(120001),
        'failures': 0,
        'retryAt': 0
      });
      await _save(raw: response.raw);
    } catch (_) {
      if (_closed || epoch != _epoch) return;
      final count = min(5, (state['failures'] as int? ?? 0) + 1);
      state['failures'] = count;
      state['next'] = max(now().millisecondsSinceEpoch + retryDelay(count),
          state['retryAt'] as int? ?? 0);
      await _save();
    } finally {
      client.close(force: true);
      _client = null;
    }
  }

  void cancel() {
    _epoch++;
    _client?.close(force: true);
  }

  Future<void> close() {
    _closed = true;
    cancel();
    return _writes;
  }
}
