import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:pub_semver/pub_semver.dart';

typedef Json = Map<String, dynamic>;
const maxFeedBytes = 512 * 1024;
const priorities = ['low', 'normal', 'high', 'critical'];
const categories = {
  'info': 'news',
  'news': 'news',
  'maintenance': 'maintenance',
  'warning': 'maintenance',
  'critical': 'maintenance',
  'update': 'updates',
  'promo': 'promotions'
};
const defaults = <String, bool>{
  'enabled': true,
  'system': true,
  'background': true,
  'news': true,
  'maintenance': true,
  'updates': true,
  'promotions': false,
  'banners': true,
};
String digest(String value) => sha256.convert(utf8.encode(value)).toString();
void _require(bool ok) {
  if (!ok) throw const FormatException('Invalid notification document');
}

int _number(dynamic v) {
  _require(v is int && v >= 1 && v <= 9007199254740991);
  return v as int;
}

String _text(dynamic v, int limit) {
  _require(v is String && v.trim().isNotEmpty && v.runes.length <= limit);
  return v as String;
}

DateTime _date(dynamic v) {
  final raw = _text(v, 24);
  _require(
      RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{3})?Z$').hasMatch(raw));
  final date = DateTime.parse(raw);
  _require(date.toIso8601String() ==
      (raw.length == 20 ? raw.replaceFirst('Z', '.000Z') : raw));
  return date;
}

Version? _version(dynamic v) {
  if (v == null) return null;
  final s = _text(v, 100);
  _require(RegExp(
          r'^(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})(?:-[0-9a-zA-Z-]+(?:\.[0-9a-zA-Z-]+)*)?(?:\+[0-9a-zA-Z-]+(?:\.[0-9a-zA-Z-]+)*)?$')
      .hasMatch(s));
  return Version.parse(s.split('+').first);
}

class Notice {
  Notice(this.data)
      : start = _date(data['published_at']),
        end = data['expires_at'] == null ? null : _date(data['expires_at']),
        min = _version(data['min_version']),
        max = _version(data['max_version']) {
    _require(RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(_text(data['id'], 128)));
    _number(data['revision']);
    _text(data['title'], 120);
    _text(data['message'], 4000);
    _require(categories.containsKey(data['type']) && priority >= 0);
    _require(end == null || end!.isAfter(start));
    _require(min == null || max == null || min! <= max!);
    for (final k in [
      'show_notification',
      if (type != 'news' || data.containsKey('show_banner')) 'show_banner',
      'dismissible',
      'pinned',
      'renotify'
    ]) {
      _require(data[k] is bool);
    }
    final p = data['platforms'];
    _require(p is List &&
        p.every((e) =>
            const ['android', 'windows', 'macos', 'linux', 'ios'].contains(e)));
    final a = action;
    if (a != null) {
      final kind = _text(a['type'], 64);
      if (kind != 'none' || a['label'] != null) _text(a['label'], 60);
      if (a['url'] != null || kind == 'open_url') _text(a['url'], 2048);
    }
  }
  final Json data;
  final DateTime start;
  final DateTime? end;
  final Version? min, max;
  String get id => data['id'];
  String get type => data['type'];
  int get revision => data['revision'];
  String get title => data['title'];
  String get message => data['message'];
  String get category => categories[type]!;
  int get priority => priorities.indexOf(data['priority']);
  bool get pinned => data['pinned'];
  bool get dismissible => data['dismissible'];
  Json? get action => data['action'];

  bool visible(DateTime now, String platform, String version,
      Map<String, bool> settings, Json journal) {
    final platforms = data['platforms'] as List;
    if (settings['enabled'] != true ||
        settings[category] != true ||
        journal[id]?['hidden'] == true ||
        now.isBefore(start) ||
        (end != null && !now.isBefore(end!)) ||
        platforms.isNotEmpty && !platforms.contains(platform)) {
      return false;
    }
    if (min == null && max == null) return true;
    final v = Version.parse(version.split('+').first);
    return (min == null || v >= min!) && (max == null || v <= max!);
  }
}

class Feed {
  Feed._(this.version, this.items);
  factory Feed.parse(String raw) {
    _require(utf8.encode(raw).length <= maxFeedBytes);
    final json = jsonDecode(raw) as Json;
    _require(json['schema_version'] is int && json['schema_version'] == 1);
    _date(json['generated_at']);
    final entries = json['notifications'] as List;
    _require(entries.length <= 200);
    final items = entries.map((e) => Notice(e as Json)).toList();
    _require(items.map((e) => e.id).toSet().length == items.length);
    return Feed._(_number(json['version']), items);
  }
  final int version;
  final List<Notice> items;

  // Copy on write so a rejected item cannot partially revoke the previous feed.
  Json merge(Json old, int now) {
    final journal = Json.of(old);
    for (final n in items) {
      final previous = journal[n.id] as Json?;
      final rev = previous?['revision'] as int? ?? 0;
      final hash = digest(jsonEncode(n.data));
      _require(
          n.revision > rev || n.revision == rev && hash == previous?['hash']);
      journal[n.id] = <String, dynamic>{
        if (previous != null &&
            (rev == n.revision || n.data['renotify'] != true))
          ...previous,
        'revision': n.revision,
        'hash': hash,
        'seen': now,
      };
    }
    final inactive = journal.keys
        .toSet()
        .difference(items.map((n) => n.id).toSet())
        .toList()
      ..sort(
          (a, b) => (journal[b]['seen'] as int).compareTo(journal[a]['seen']));
    for (final (idx, k) in inactive.indexed) {
      if (idx >= 800 ||
          now - journal[k]['seen'] > const Duration(days: 90).inMilliseconds) {
        journal.remove(k);
      }
    }
    return journal;
  }
}

int retryDelay(int failures) =>
    [5, 10, 20, 30, 60][(failures - 1).clamp(0, 4)] * 60000;
