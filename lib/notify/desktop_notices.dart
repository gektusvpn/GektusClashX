import 'dart:io';

import 'package:flutter/services.dart';

import 'desktop.dart';
import 'protocol.dart';

/// One native slot shared by GektusNotify deliveries. Only the main Flutter
/// engine registers the channel. Server-provided actions never reach the OS.
class DesktopNotices {
  static const _channel = MethodChannel('com.gektus.clashx/desktop-notices');
  static bool get supported =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;

  final _shown = <String, int>{};
  bool get hasDelivery => _shown.isNotEmpty;

  void listen(void Function(String) onTap) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'tap' && call.arguments is String) {
        onTap(call.arguments as String);
      }
    });
  }

  void dispose() => _channel.setMethodCallHandler(null);

  Future<T?> _invoke<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<String?> takeTap() => _invoke<String>('ready');

  Future<String> permission({bool request = false}) async {
    if (!Platform.isMacOS) return 'allowed';
    return await _invoke<String>(request ? 'request' : 'status') ?? 'denied';
  }

  Future<void> clear() async {
    _shown.clear();
    await _invoke<void>('cancel');
  }

  /// Called on the controller's serial queue, including local date changes.
  Future<void> sync(
    DesktopFeed feed,
    List<Notice> items, {
    required bool enabled,
    required bool Function() current,
    required String Function(int) summary,
  }) async {
    final eligible = {
      for (final n in items)
        if (enabled &&
            n.data['show_notification'] == true &&
            feed.journal[n.id]?['read'] != true)
          n.id: n,
    };
    if (_shown.entries.any((e) => eligible[e.key]?.revision != e.value)) {
      await clear();
    }
    if (!current()) return;
    // Record even suppressed deliveries. Re-enabling alerts must not replay
    // everything that arrived while notifications were muted.
    final pending = await feed.reserve(items);
    if (!current()) return;
    final fresh = pending.where((n) => eligible.containsKey(n.id)).toList();
    if (fresh.isEmpty) return;
    final single = fresh.length == 1;
    final title = single ? fresh.first.title : summary(fresh.length);
    final body = single
        ? fresh.first.message
        : fresh.take(4).map((n) => n.title).join('\n');
    _shown
      ..clear()
      ..addEntries(fresh.map((n) => MapEntry(n.id, n.revision)));
    await _invoke<void>('show', {
      'target': '${feed.key}.${single ? fresh.first.id : "*"}',
      'title': title.replaceAll(RegExp(r'[\x00-\x1f]'), ' '),
      'body': body.replaceAll('\x00', ''),
    });
  }
}
