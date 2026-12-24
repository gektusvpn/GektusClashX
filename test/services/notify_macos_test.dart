import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/models/profile.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/notify/desktop.dart';
import 'package:gektusclashx/notify/protocol.dart';
import 'package:gektusclashx/notify/source.dart';
import 'package:gektusclashx/state.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _Paths extends PathProviderPlatform {
  _Paths(this.root);
  final Directory root;

  @override
  Future<String> getApplicationSupportPath() async => root.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.gektus.clashx/desktop-notices');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final paths = PathProviderPlatform.instance;
  const feed = 'https://notify.example.org/latest.json';
  const profile = Profile(
    id: 'existing',
    autoUpdateDuration: Duration(days: 1),
    url: 'https://sub.example.org/sub/abc',
    providerHeaders: {
      NotifySources.header: feed,
      NotifySources.verified: feed,
    },
  );
  late Directory root;
  late File settings;
  late NotifyController controller;
  late Completer<String> decision;
  late String status;
  late List<String> calls;
  late StreamController<String> events;

  setUp(() async {
    root = await Directory.systemTemp.createTemp();
    PathProviderPlatform.instance = _Paths(root);
    globalState.appVersionTag = '1.0.0';
    final dir = await notifyDirectory();
    settings = File('${dir.path}/settings.json');
    // Load a real cached message and keep the test entirely offline.
    final raw = jsonDecode(
        await File('test/fixtures/notify/maintenance.json').readAsString());
    raw['notifications'][0]['published_at'] = '2020-01-01T00:00:00Z';
    raw['notifications'][0]['expires_at'] = null;
    final body = jsonEncode(raw);
    final key = digest(feed);
    await File('${dir.path}/$key.cache').writeAsString(body);
    await File('${dir.path}/$key.json').writeAsString(jsonEncode({
      'hash': digest(body),
      'journal':
          Feed.parse(body).merge({}, DateTime.now().millisecondsSinceEpoch),
      'retryAt':
          DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch,
    }));
    decision = Completer<String>();
    status = 'ask';
    calls = [];
    events = StreamController.broadcast();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      events.add(call.method);
      if (call.method == 'status') return status;
      if (call.method == 'request') return status = await decision.future;
      return null;
    });
    controller = NotifyController(
        sources: NotifySources('https://sub.example.org|$feed', ''),
        isMacOS: true)
      ..start((_) {})
      ..didChangeAppLifecycleState(AppLifecycleState.resumed);
  });

  tearDown(() async {
    controller.dispose();
    if (!decision.isCompleted) decision.complete('denied');
    await events.close();
    messenger.setMockMethodCallHandler(channel, null);
    PathProviderPlatform.instance = paths;
    await root.delete(recursive: true);
  });

  Future<String> next(String method) => events.stream
      .firstWhere((event) => event == method)
      .timeout(const Duration(seconds: 3));

  Future<void> bind() async {
    final ready = next('ready');
    controller.bind(profile, [profile]);
    await ready;
  }

  test('existing subscription prompts before delivery without blocking inbox',
      () async {
    await bind();
    expect(calls, ['cancel', 'status', 'request', 'ready']);
    expect(controller.items, hasLength(1));
    expect(controller.systemEnabled, isFalse);
    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await controller.set('news', value: false);
    expect(calls.where((m) => m == 'request'), hasLength(1));
    expect(calls, isNot(contains('show')));
    final shown = next('show');
    decision.complete('allowed');
    await shown;
    expect(controller.systemEnabled, isTrue);
    expect(calls.where((m) => m == 'show'), hasLength(1));
  });

  test('new subscription prompts only after source verification', () async {
    final unverified =
        profile.copyWith(providerHeaders: const {NotifySources.header: feed});
    final checked = next('cancel');
    controller.bind(unverified, [unverified]);
    await checked;
    expect(calls, isNot(contains('request')));
    await bind();
    expect(calls.where((m) => m == 'request'), hasLength(1));
  });

  test('changing profiles while deciding does not trigger a second request',
      () async {
    await bind();
    final cleared = next('cancel');
    final other = profile.copyWith(id: 'other', providerHeaders: {});
    controller.bind(other, [other, profile]);
    await cleared;
    await bind();
    final denied = Completer<void>();
    controller.addListener(() {
      if (!controller.permitted && !denied.isCompleted) denied.complete();
    });
    decision.complete('denied');
    await denied.future.timeout(const Duration(seconds: 3));
    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await controller.set('news', value: false);
    expect(calls.where((m) => m == 'request'), hasLength(1));
    expect(calls, isNot(contains('show')));
    expect(controller.items, hasLength(1));
  });

  test('silent launch waits for foreground before requesting', () async {
    controller.didChangeAppLifecycleState(AppLifecycleState.hidden);
    await bind();
    expect(calls, isNot(contains('request')));
    final requested = next('request');
    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await requested;
  });

  for (final previous in ['allowed', 'denied']) {
    test('respects existing macOS decision: $previous', () async {
      status = previous;
      await bind();
      expect(controller.systemEnabled, previous == 'allowed');
      expect(calls, isNot(contains('request')));
    });
  }

  for (final key in ['enabled', 'system']) {
    test('respects saved $key opt-out until manually re-enabled', () async {
      await settings.writeAsString(jsonEncode({key: false}));
      await bind();
      expect(calls, isNot(contains('request')));
      await controller.set(key, value: true);
      expect(calls.where((m) => m == 'request'), hasLength(1));
    });
  }
}
