import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/clash/desktop_start.dart';
import 'package:gektusclashx/clash/interface.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/card.dart';
import 'package:gektusclashx/widgets/card.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/news_test_app.dart';

class _Paths extends PathProviderPlatform {
  _Paths(this.root);
  final String root;
  @override
  Future<String?> getApplicationSupportPath() async => root;
  @override
  Future<String?> getTemporaryPath() async => root;
  @override
  Future<String?> getDownloadsPath() async => root;
}

class _Controller extends AppController {
  _Controller(super.context, super.ref);
  AuthorizeCode authorization = AuthorizeCode.success;
  int prompts = 0;

  @override
  Future<AuthorizeCode> authorizeCore() async {
    prompts++;
    return authorization;
  }
}

class _RetryController extends _Controller {
  _RetryController(super.context, super.ref);

  int restarts = 0;
  CoreRestartReason? restartReason;
  int starts = 0;

  @override
  Future<void> restartCore(
      {CoreRestartReason reason = CoreRestartReason.manual}) async {
    restartReason = reason;
    restarts++;
  }

  @override
  Future<void> updateStatus(bool isStart, {bool startup = false}) async {
    if (isStart) starts++;
  }
}

class _Core extends Fake implements ClashHandlerInterface {
  final events = <String>[];
  final switches = <String>[];
  String selected = 'A';
  String setupError = '';
  Completer<void>? confirmation;
  bool reject = false;
  Completer<Map>? delayedGroups;

  @override
  Future<bool> forceGc() async => true;
  @override
  Future<void> reStart() async => events.add('restart');
  @override
  Future<bool> get isInit async {
    events.add('attach');
    return true;
  }

  @override
  void startLog() {}
  @override
  void stopLog() {}
  @override
  Future<Result> getConfig(String path, {bool candidate = false}) async =>
      Result.success(<String, dynamic>{});

  @override
  Future<String> setupConfig(SetupParams params,
      {String? operationId, String? snapshotKey}) async {
    events.add('setup:${params.profileId}:${params.config["tun"]["enable"]}');
    return setupError;
  }

  @override
  Future<String> getExternalProviders() async => '';

  @override
  Future<Map> getProxies({required String? snapshot}) async {
    events.add('groups');
    final delayed = delayedGroups;
    delayedGroups = null;
    if (delayed != null) return delayed.future;
    return {
      'snapshot': 'current',
      'proxies': {
        'GLOBAL': {
          'name': 'GLOBAL',
          'type': 'Selector',
          'all': ['Servers']
        },
        'Servers': {
          'name': 'Servers',
          'type': 'Selector',
          'now': selected,
          'fixed': selected,
          'hidden': false,
          'all': ['A', 'B', 'C'],
        },
        for (final name in ['A', 'B', 'C'])
          name: {'name': name, 'type': 'Direct'},
      }
    };
  }

  @override
  Future<String> proxySwitch(Map<String, Object?> request) async {
    if (request['operation-id'] == null) {
      return '{"status":"state","revision":"r1"}';
    }
    if (request['query'] != true) {
      switches.add(request['proxy-name']! as String);
      await confirmation?.future;
      if (!reject) selected = switches.last;
    }
    return jsonEncode({
      'status': reject ? 'rejected' : 'accepted',
      'revision': 'r1',
      'current': selected,
      'selected': selected,
    });
  }
}

Future<(_Controller, WidgetRef)> _mount(WidgetTester tester, _Core core) async {
  initializeNewsTestState();
  clashCore.clashInterface = core;
  globalState.config = const Config(
    themeProps: ThemeProps(),
    currentProfileId: 'test',
    profiles: [Profile(id: 'test', autoUpdateDuration: Duration(hours: 1))],
  );
  late _Controller controller;
  late WidgetRef ref;
  await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
    navigatorKey: globalState.navigatorKey,
    localizationsDelegates: const [AppLocalizations.delegate],
    home: Consumer(builder: (context, widgetRef, _) {
      ref = widgetRef;
      globalState.measure = Measure.of(context, TextScaler.noScaling);
      globalState.appController = controller = _Controller(context, ref);
      return Scaffold(
          body: Row(children: [
        for (final name in ['A', 'B', 'C'])
          SizedBox(
              width: 200,
              child: ProxyCard(
                groupName: 'Servers',
                testUrl: null,
                groupType: GroupType.Selector,
                proxy: Proxy(name: name, type: 'Direct'),
                type: ProxyCardType.min,
              )),
      ]));
    }),
  )));
  await tester.pumpAndSettle();
  return (controller, ref);
}

void main() {
  final originalPaths = PathProviderPlatform.instance;
  late Directory root;
  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('desktop-proxy-');
    PathProviderPlatform.instance = _Paths(root.path);
    SharedPreferences.setMockInitialValues({});
    await AppLocalizations.load(const Locale('en'));
    await appPath.homeDirPath;
    await preferences.isInit;
  });
  tearDown(() => debouncer.cancel(FunctionTag.addCheckIpNum));
  tearDownAll(() async {
    await fileLogger.dispose();
    PathProviderPlatform.instance = originalPaths;
    await root.delete(recursive: true);
  });

  testWidgets(
      'desktop retry dialog respects cancellation and the requested VPN state',
      (tester) async {
    final (_, ref) = await _mount(tester, _Core());
    final controller =
        _RetryController(tester.element(find.byType(Scaffold)), ref);
    final dialog = controller
        .showDesktopStartFailure((status: ListenerStatus.port, port: 17890));
    await tester.pumpAndSettle();
    expect(find.textContaining('17890', findRichText: true), findsWidgets);
    await tester.tap(find.text(appLocalizations.cancel));
    await tester.pumpAndSettle();
    await dialog;
    expect(controller.starts, 0);
    expect(controller.restarts, 0);

    final retry = controller.showDesktopStartFailure(
        (status: ListenerStatus.unavailable, port: null),
        connectOnRetry: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text(appLocalizations.retry));
    await tester.pumpAndSettle();
    await retry;
    expect(controller.restarts, 1);
    expect(controller.restartReason, CoreRestartReason.listenerRetry);
    expect(controller.starts, 0);
  });

  testWidgets(
      'authorization inside profile setup restores locations and releases the queue',
      (tester) async {
    final core = _Core();
    final (controller, ref) = await _mount(tester, core);
    await tester.runAsync(() async {
      await controller
          .applyProfile(silence: true)
          .timeout(const Duration(seconds: 2));
      await controller
          .applyProfile(silence: true)
          .timeout(const Duration(seconds: 2));
    });
    expect(tester.takeException(), isNull);
    expect(controller.prompts, 1);
    expect(core.events, [
      'restart',
      'attach',
      'setup:test:true',
      'groups',
      'setup:test:true',
      'groups'
    ]);
    expect(ref.read(currentNavigationsStateProvider).value.map((e) => e.label),
        contains(PageLabel.proxies));
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'A');
  });

  testWidgets(
      'proxy card dispatches without a debounce and selects on confirmation',
      (tester) async {
    final core = _Core()..confirmation = Completer<void>();
    final (controller, ref) = await _mount(tester, core);
    await controller.updateGroups();
    await tester.pump();
    await tester.tap(find.byType(CommonCard).at(1));
    await tester.pump();
    expect(core.switches, ['B']);
    final card = find.byType(CommonCard).at(1);
    expect(tester.widget<CommonCard>(card).isPending, isTrue);
    expect(tester.widget<CommonCard>(card).isSelected, isFalse);
    expect(globalState.config.currentProfile?.selectedMap, isEmpty);
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'A');
    core.confirmation!.complete();
    await tester.pump();
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'B');
    expect(tester.widget<CommonCard>(card).isSelected, isTrue);
    expect(tester.widget<CommonCard>(card).isPending, isFalse);
    expect(globalState.config.currentProfile?.selectedMap['Servers'], 'B');
  });

  testWidgets('denying authorization keeps the locations usable without TUN',
      (tester) async {
    final core = _Core();
    final (controller, ref) = await _mount(tester, core);
    controller.authorization = AuthorizeCode.error;
    await tester.runAsync(() async {
      await controller
          .applyProfile(silence: true)
          .timeout(const Duration(seconds: 2));
    });
    expect(core.events, ['setup:test:false', 'groups']);
    expect(ref.read(realTunEnableProvider), isFalse);
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'A');
  });

  testWidgets('failed setup after restart propagates and allows retry',
      (tester) async {
    final core = _Core()..setupError = 'rejected';
    final (controller, ref) = await _mount(tester, core);
    await tester.runAsync(() async {
      await expectLater(
          controller
              .applyProfile(silence: true)
              .timeout(const Duration(seconds: 2)),
          throwsStateError);
      expect(ref.read(groupsProvider), isEmpty);
      core.setupError = '';
      await controller
          .applyProfile(silence: true)
          .timeout(const Duration(seconds: 2));
    });
    expect(controller.prompts, 1);
    expect(core.events,
        ['restart', 'attach', 'setup:test:true', 'setup:test:true', 'groups']);
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'A');
  });

  testWidgets('rejection clears pending feedback and retains confirmed route',
      (tester) async {
    final core = _Core()..reject = true;
    final (controller, ref) = await _mount(tester, core);
    await controller.updateGroups();
    await tester.pump();
    await tester.tap(find.byType(CommonCard).at(1));
    await tester.pumpAndSettle();
    expect(ref.read(pendingProxyProvider('Servers')), isNull);
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'A');
    expect(globalState.config.currentProfile?.selectedMap['Servers'], 'A');
  });

  testWidgets(
      'rapid clicks skip stale queued targets and retain only the last choice',
      (tester) async {
    final core = _Core()..confirmation = Completer<void>();
    final (controller, ref) = await _mount(tester, core);
    await controller.updateGroups();
    await tester.pump();
    await tester.tap(find.byType(CommonCard).at(1));
    await tester.pump();
    await tester.tap(find.byType(CommonCard).at(0));
    await tester.tap(find.byType(CommonCard).at(2));
    await tester.pump();
    expect(core.switches, ['B']);
    expect(ref.read(pendingProxyProvider('Servers')), 'C');
    core.confirmation!.complete();
    await tester.pumpAndSettle();
    expect(core.switches, ['B', 'C']);
    expect(ref.read(pendingProxyProvider('Servers')), isNull);
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'C');
    expect(globalState.config.currentProfile?.selectedMap['Servers'], 'C');
  });

  testWidgets(
      'empty response from an obsolete refresh cannot trigger IPC retries',
      (tester) async {
    final delayed = Completer<Map>();
    final core = _Core()..delayedGroups = delayed;
    final (controller, ref) = await _mount(tester, core);
    final obsolete = controller.updateGroups();
    await controller.updateGroups();
    delayed.complete({});
    await obsolete;
    expect(core.events, ['groups', 'groups']);
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'A');
  });
}
