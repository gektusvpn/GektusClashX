import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';

import 'desktop.dart';
import 'desktop_notices.dart';
import 'protocol.dart';
import 'source.dart';

const _channel = MethodChannel('com.gektus.clashx/notify');
final notifyProvider = ChangeNotifierProvider((ref) => NotifyController());

extension on NotifySources {
  String? sourceFor(Profile? p) =>
      p == null ? null : resolve(p.url, p.providerHeaders);
}

String get _version => globalState.appVersionTag.isEmpty
    ? '${globalState.packageInfo.version}${globalState.isPre ? '-pre' : ''}'
    : globalState.appVersionTag;

Future<void> configureNotifications(
    Profile? current, List<Profile> profiles) async {
  try {
    await _channel.invokeMethod<void>('configure', {
      'version': _version,
      'source': NotifySources.configured.sourceFor(current),
      'allowed': profiles
          .map(NotifySources.configured.sourceFor)
          .whereType<String>()
          .toSet()
          .toList(),
    });
  } catch (_) {
    // A notification failure never fails a subscription refresh.
  }
}

void attachNotifications(WidgetRef ref, void Function(String?) open) {
  final service = ref.read(notifyProvider)..start(open);
  void bind() => service.bind(
      ref.read(currentProfileProvider), ref.read(profilesProvider));
  ref
    ..listenManual(currentProfileProvider, (_, __) => bind())
    ..listenManual(profilesProvider, (_, __) => bind());
  if (Platform.isAndroid) {
    ref.listenManual(runTimeProvider.select((t) => t != null),
        (_, on) => service.vpn(value: on),
        fireImmediately: true);
  }
  bind();
}

class NotifyController extends ChangeNotifier with WidgetsBindingObserver {
  NotifyController({NotifySources? sources, bool? isMacOS})
      : _sources = sources ?? NotifySources.configured,
        _isMacOS = isMacOS ?? Platform.isMacOS;

  final NotifySources _sources;
  final bool _isMacOS;
  String? source;
  bool get enabled => source != null && (settings['enabled'] ?? false);
  bool permitted = true;
  Map<String, bool> settings = {...defaults};
  List<Notice> items = [];
  Json journal = {};
  DateTime? last;
  bool refreshing = false;
  bool isRead(Notice n) => journal[n.id]?['read'] == true;
  int get unread => items.where((n) => !isRead(n)).length;
  Notice? get banner {
    if (!enabled || settings['banners'] != true) return null;
    final list = items
        .where((n) =>
            n.data['show_banner'] == true &&
            journal[n.id]?['dismissed'] != true)
        .toList()
      ..sort((a, b) => a.priority == b.priority
          ? _order(a, b)
          : b.priority.compareTo(a.priority));
    return list.firstOrNull;
  }

  int _order(Notice a, Notice b) => a.pinned == b.pinned
      ? b.start.compareTo(a.start)
      : a.pinned
          ? -1
          : 1;
  DesktopFeed? _desktop;
  final _notices = DesktopNotices();
  bool _needsPermission = false;
  bool _requestedPermission = false;
  bool _requestPending = false;
  bool get _systemConfigured => settings['system'] ?? false;
  bool get systemEnabled => permitted && !_needsPermission && _systemConfigured;

  void _applyPermission(String status) {
    _needsPermission = status == 'ask';
    permitted = status != 'denied';
  }

  Future<void> _permission({bool manual = false}) async {
    if (!_isMacOS || _requestPending) return;
    final generation = _generation;
    final status = await _notices.macOSPermission();
    if (_disposed || generation != _generation) return;
    _applyPermission(status);
    if (!_needsPermission ||
        !_foreground ||
        !enabled ||
        !_systemConfigured ||
        (_requestedPermission && !manual)) {
      return;
    }

    // macOS can leave the prompt unanswered. Keep the inbox and sync running.
    _requestedPermission = true;
    _requestPending = true;
    unawaited(_requestPermission());
  }

  Future<void> _requestPermission() async {
    final status = await _notices.macOSPermission(request: true);
    await _queue(() async {
      // The decision applies to the app, even if the active profile changed.
      _requestPending = false;
      _applyPermission(status);
      _updateDesktop();
    });
  }

  void _desktopTap(String target) {
    final desk = _desktop;
    if (desk == null || !enabled || !target.startsWith('${desk.key}.')) return;
    final id = target.substring(desk.key.length + 1);
    _open?.call(items.any((n) => n.id == id) ? id : null);
  }

  late Directory _dir;
  Timer? _network, _date;
  int _generation = 0;
  bool _vpn = false, _foreground = true, _disposed = false, _bound = false;
  String? _signature;
  void Function(String?)? _open;
  Feed? _nativeFeed;
  String? _nativeHash;
  late Future<void> _jobs = Future.value();
  Future<void> _queue(Future<void> Function() fn) =>
      _jobs = _jobs.then((_) async {
        if (!_disposed) await fn();
      }).catchError((Object _) {});
  void start(void Function(String?) open) {
    _open = open;
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground =
        state == AppLifecycleState.resumed || (!_isMacOS && state == null);
    if (Platform.isAndroid) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'changed') await _queue(_snapshot);
      });
    } else if (DesktopNotices.supported) {
      _notices.listen(_desktopTap);
    }
  }

  void bind(Profile? profile, List<Profile> profiles) {
    final next = _sources.sourceFor(profile);
    final allowed =
        profiles.map(_sources.sourceFor).whereType<String>().toSet();
    final signature = jsonEncode([next, allowed.toList()..sort()]);
    if (_signature == signature) return;
    _signature = signature;
    final generation = ++_generation;
    final previous = _desktop;
    previous?.cancel();
    _desktop = null;
    _network?.cancel();
    _date?.cancel();
    _nativeHash = null;
    _nativeFeed = null;
    refreshing = false;
    source = next;
    last = null;
    journal = {};
    items = [];
    _bound = false;
    unawaited(_queue(() async {
      await previous?.close();
      if (generation != _generation) return;
      notifyListeners();
      if (Platform.isAndroid) {
        await configureNotifications(profile, profiles);
        if (generation != _generation) return;
        _bound = true;
        await _owner();
        await _snapshot();
      } else {
        if (_notices.hasDelivery || _isMacOS) {
          await _notices.clear();
        }
        final dir = _dir = await notifyDirectory();
        final alive = allowed.map(digest).toSet();
        await for (final f in dir.list()) {
          final name = f.uri.pathSegments.last;
          if (RegExp(r'^[a-f0-9]{64}\.(json|cache)(\.tmp)?$').hasMatch(name) &&
              !alive.contains(name.split('.').first)) {
            await f.delete();
          }
        }
        if (generation != _generation || next == null) return;
        settings = {
          ...defaults,
          ...(await readState(File('${dir.path}/settings.json')))
              .cast<String, bool>()
        };
        final desk = DesktopFeed(dir, next);
        if (enabled) await desk.load();
        if (generation != _generation || _disposed) return;
        await _permission();
        if (generation != _generation || _disposed) return;
        _desktop = desk;
        _bound = true;
        _updateDesktop();
        if (_isMacOS) {
          final tap = await _notices.takeTap();
          if (tap != null && generation == _generation) _desktopTap(tap);
        }
        unawaited(refresh(event: true));
      }
    }));
  }

  Future<void> _owner() async {
    if (_bound) {
      await _channel.invokeMethod<void>(
          'owner', source != null && _foreground && !_vpn);
    }
  }

  void vpn({required bool value}) {
    _vpn = value;
    unawaited(_queue(_owner));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (Platform.isAndroid) {
      unawaited(_queue(() async {
        await _owner();
        if (_foreground) {
          await _snapshot();
          if (_vpn && enabled) unawaited(refresh(event: true));
        }
      }));
    } else if (_foreground) {
      unawaited(_queue(() async {
        if (_desktop == null) return;
        await _permission();
        _updateDesktop();
        unawaited(refresh(event: true));
      }));
    }
  }

  Future<void> _snapshot() async {
    final gen = _generation;
    if (!_bound || source == null || _disposed) return;
    final json = jsonDecode(
            (await _channel.invokeMethod<String>('snapshot', _nativeHash))!)
        as Json;
    if (gen != _generation || json['key'] != digest(source!) || _disposed) {
      return;
    }
    settings = {
      ...defaults,
      ...(json['settings'] as Json).cast<String, bool>()
    };
    permitted = json['permitted'] == true;
    final raw = json['raw'] as String?;
    final hash = json['hash'] as String?;
    if (hash != _nativeHash) {
      _nativeFeed = raw == null ? null : Feed.parse(raw);
      _nativeHash = hash;
    }
    journal = json['journal'] ?? {};
    _render(_nativeFeed, json['last'] ?? 0);
    if (!_foreground) return;
    final tap = await _channel.invokeMethod<String>('tap');
    if (tap != null &&
        _foreground &&
        gen == _generation &&
        enabled &&
        !_disposed) {
      final id = tap.startsWith('${json['key']}.') ? tap.substring(65) : null;
      _open?.call(items.any((n) => n.id == id) ? id : null);
    }
  }

  void _render(Feed? feed, int stamp) {
    if (_disposed) return;
    last = stamp > 0 ? DateTime.fromMillisecondsSinceEpoch(stamp) : null;
    final now = DateTime.now();
    _date?.cancel();
    items = [];
    DateTime? boundary;
    if (enabled && feed != null) {
      for (final n in feed.items) {
        if (n.visible(
            now, Platform.operatingSystem, _version, settings, journal)) {
          items.add(n);
        }
        for (final d in [n.start, n.end]) {
          if (d != null &&
              d.isAfter(now) &&
              (boundary == null || d.isBefore(boundary))) {
            boundary = d;
          }
        }
      }
      items.sort(_order);
    }
    if (boundary != null) {
      _date = Timer(boundary.difference(now), () => _render(feed, stamp));
    }
    final desk = _desktop;
    if (desk != null && DesktopNotices.supported) {
      final visible = items;
      bool current() => !_disposed && desk == _desktop && feed == desk.feed;
      unawaited(_queue(() async {
        if (!current() || visible != items) return;
        // Don't mark a new message as delivered while the user is deciding.
        if (_requestPending && enabled && _systemConfigured) return;
        await _notices.sync(desk, visible,
            enabled: enabled && systemEnabled,
            current: current,
            summary: (count) => AppLocalizations.current.notifySummary(count));
      }));
    }
    notifyListeners();
  }

  void _updateDesktop() {
    final d = _desktop;
    if (d == null || _disposed) return;
    journal = d.journal;
    _render(d.feed, d.state['last'] ?? 0);
    _network?.cancel();
    if (enabled) {
      final ms =
          (d.next - DateTime.now().millisecondsSinceEpoch).clamp(1000, 3600000);
      _network = Timer(Duration(milliseconds: ms), refresh);
    }
  }

  Future<void> refresh({bool manual = false, bool event = false}) async {
    if (!enabled || !_bound || refreshing || _disposed) return;
    final gen = _generation;
    refreshing = true;
    notifyListeners();
    try {
      if (Platform.isAndroid) {
        await _channel.invokeMethod<void>(
            'refresh', manual ? 'manual' : 'event');
        await _queue(_snapshot);
      } else {
        await _desktop?.check(manual: manual, event: event);
        if (gen == _generation) _updateDesktop();
      }
    } catch (_) {
      // Keep the last good feed visible offline.
    } finally {
      if (gen == _generation && !_disposed) {
        refreshing = false;
        notifyListeners();
      }
    }
  }

  Future<void> mark(String field, [Notice? notice]) {
    final url = source;
    if (!enabled || url == null || notice != null && !items.contains(notice)) {
      return Future.value();
    }
    final targets = notice == null ? [...items] : [notice];
    return _queue(() async {
      if (url != source) return;
      if (Platform.isAndroid) {
        await _channel.invokeMethod<void>('mark', {
          'key': digest(url),
          'id': notice?.id,
          'revision': notice?.revision ?? 0,
          'field': field
        });
        await _snapshot();
      } else {
        await _desktop?.mark(targets, field);
        _updateDesktop();
      }
    });
  }

  Future<void> set(String key, {required bool value}) => _queue(() async {
        if (Platform.isAndroid) {
          await _channel
              .invokeMethod<void>('set', {'key': key, 'value': value});
          await _snapshot();
        } else {
          settings[key] = value;
          if (value && (key == 'system' || key == 'enabled')) {
            await _permission(manual: key == 'system');
          }
          if (!enabled) _desktop?.cancel();
          await writeAtomic(
              File('${_dir.path}/settings.json'), jsonEncode(settings));
          if (key == 'enabled' && value) await _desktop?.load();
          _updateDesktop();
          if (key == 'enabled' && value) unawaited(refresh(event: true));
        }
      });
  Future<void> systemSettings() =>
      _queue(() => _channel.invokeMethod<void>('settings'));

  @override
  void dispose() {
    _disposed = true;
    if (_open != null) WidgetsBinding.instance.removeObserver(this);
    _network?.cancel();
    _date?.cancel();
    unawaited(_desktop?.close());
    if (Platform.isAndroid) _channel.setMethodCallHandler(null);
    if (DesktopNotices.supported && _open != null) _notices.dispose();
    super.dispose();
  }
}
