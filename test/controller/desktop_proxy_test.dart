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
import 'package:gektusclashx/common/profile_candidate.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/manager/clash_manager.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/card.dart';
import 'package:gektusclashx/views/proxies/list.dart';
import 'package:gektusclashx/widgets/card.dart';
import 'package:gektusclashx/widgets/text.dart';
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
  int profileApplications = 0;

  @override
  Future<void> applyProfile({bool silence = false}) async {
    profileApplications++;
    await super.applyProfile(silence: silence);
  }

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
  Map<String, Object>? probeTotals;
  String selected = 'A';
  String? fixed;
  String mode = 'rule';
  final modeRequests = <Map<String, Object?>>[];
  bool loseReply = false;
  bool prompt = false;
  List<String> members = ['A', 'B', 'C'];
  String setupError = '';
  String appliedOperation = '';
  final setups = <SetupParams>[];
  final closeOnSwitch = <bool>[];

  @override
  Future<bool> setState(CoreState state) async => true;

  @override
  Future<String> getAppliedSetup({String? profileId}) async =>
      'session/$appliedOperation/';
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
      {String? operationId,
      String? snapshotKey,
      bool closeConnections = false}) async {
    events.add('setup:${params.profileId}:${params.config["tun"]["enable"]}');
    setups.add(params);
    closeOnSwitch.add(closeConnections);
    if (setupError.isEmpty) appliedOperation = operationId ?? '';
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
      if (probeTotals != null) 'probes': probeTotals,
      'proxies': {
        'GLOBAL': {
          'name': 'GLOBAL',
          'type': 'Selector',
          'all': ['Servers'],
          'now': prompt ? 'REJECT' : 'Servers',
          'requires-choice': prompt,
        },
        'Servers': {
          'name': 'Servers',
          'type': 'Selector',
          'now': selected,
          'fixed': fixed ?? selected,
          'hidden': false,
          'all': members,
        },
        for (final name in ['A', 'B', 'C'])
          name: {'name': name, 'type': 'Direct'},
      }
    };
  }

  @override
  Future<String> proxySwitch(Map<String, Object?> request) async {
    if (request['routing-mode'] case final String target) {
      modeRequests.add(request);
      if (request['query'] == true) {
        return jsonEncode({'status': 'state', 'routing-mode': mode});
      }
      if (prompt) return '{"status":"choose"}';
      await confirmation?.future;
      if (reject) return '{"status":"rejected"}';
      mode = target;
      if (loseReply) return '';
      return jsonEncode({'status': 'accepted', 'routing-mode': target});
    }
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

Future<(_Controller, WidgetRef)> _mount(WidgetTester tester, _Core core,
    {bool header = false, bool listenForChanges = false}) async {
  initializeNewsTestState();
  clashCore.clashInterface = core;
  globalState.config = const Config(
    themeProps: ThemeProps(),
    patchClashConfig: ClashConfig(globalUa: 'ProfileTest'),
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
      final scaffold = Scaffold(
          body: Column(children: [
        if (header)
          const ProxyGroupCard(
              group: Group(name: 'Servers', type: GroupType.Selector),
              proxies: [],
              isFirst: true,
              isLast: true),
        Row(children: [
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
        ]),
      ]));
      return listenForChanges ? ClashManager(child: scaffold) : scaffold;
    }),
  )));
  await tester.pumpAndSettle();
  return (controller, ref);
}

class _LocalHttp extends HttpOverrides {}

Future<void> _withSubscription(
    WidgetTester tester,
    _Core core,
    Future<void> Function(_Controller controller, WidgetRef ref, String url)
        run,
    {Map<String, String> headers = const {}}) async {
  final (initial, ref) = await _mount(tester, core, listenForChanges: true);
  ref.read(realTunEnableProvider.notifier).value = true;
  await tester.runAsync(() async {
    // Create the setup queue in the same real-time zone as the loopback server.
    final controller = _Controller(initial.context, ref);
    globalState.appController = controller;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sendDeviceHeaders', false);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response.headers.set('announce', 'New profile');
      headers.forEach(request.response.headers.set);
      request.response.write('proxies: []');
      await request.response.close();
    });
    try {
      await HttpOverrides.runWithHttpOverrides(
          () => run(controller, ref, 'http://127.0.0.1:${server.port}/sub')
              .timeout(const Duration(seconds: 8)),
          _LocalHttp());
    } finally {
      await server.close(force: true);
      await prefs.remove('sendDeviceHeaders');
    }
  });
  expect(tester.takeException(), isNull);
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
      'locations header and selection follow the active member through removal and return',
      (tester) async {
    final core = _Core();
    final (controller, ref) = await _mount(tester, core, header: true);
    await controller.updateGroups();
    ref.read(profilesProvider.notifier).updateProfile(
        'test', (profile) => profile.copyWith(selectedMap: {'Servers': 'B'}));
    await tester.pump();
    Future<void> verify(String current, List<String> members) async {
      core
        ..selected = current
        ..fixed = 'B'
        ..members = members;
      await controller.updateGroups();
      await tester.pump();
      final header = find.descendant(
          of: find.byType(ProxyGroupCard), matching: find.byType(EmojiText));
      expect(tester.widgetList<EmojiText>(header).map((text) => text.text),
          ['Servers', current]);
      final cards =
          tester.widgetList<CommonCard>(find.byType(CommonCard)).toList();
      expect(cards.map((card) => card.isSelected),
          ['A', 'B', 'C'].map((name) => name == current));
      expect(ref.read(getSelectedProxyNameProvider('Servers')), current);
      expect(ref.read(selectedMapProvider)['Servers'], 'B');
    }

    await verify('B', ['C', 'A', 'B']);
    await verify('C', ['C', 'A']);
    await verify('B', ['A', 'B', 'C']);
  });

  testWidgets('nested automatic groups resolve even when omitted from GLOBAL',
      (tester) async {
    final core = _Core()
      ..delayedGroups = Completer<Map>()
      ..selected = 'B';
    core.delayedGroups!.complete({
      'snapshot': 'nested',
      'proxies': {
        'GLOBAL': {
          'name': 'GLOBAL',
          'type': 'Selector',
          'all': ['Servers'],
          'now': 'Servers'
        },
        'Servers': {
          'name': 'Servers',
          'type': 'Selector',
          'all': ['LTE'],
          'now': 'LTE',
          'fixed': 'lost'
        },
        'LTE': {
          'name': 'LTE',
          'type': 'Fallback',
          'all': ['A', 'C'],
          'now': 'C',
          'hidden': true,
          'fixed': ''
        },
        for (final name in ['A', 'C']) name: {'name': name, 'type': 'Direct'},
      },
    });
    final (controller, ref) = await _mount(tester, core);
    await controller.updateGroups();
    expect(ref.read(getSelectedProxyNameProvider('Servers')), 'LTE');
    expect(ref.read(getProxyCardStateProvider('Servers')).proxyName, 'C');
    expect(ref.read(getProxyNameProvider('LTE')), isEmpty);
    expect(ref.read(getSelectedProxyNameProvider('LTE')), 'C');
  });

  testWidgets(
      'mode changes require confirmation and ambiguous results are read back',
      (tester) async {
    final core = _Core()..confirmation = Completer<void>();
    final (controller, ref) = await _mount(tester, core);
    final switching = controller.changeMode(Mode.global);
    await tester.pump();
    expect(core.modeRequests.single['close-connections'],
        ref.read(appSettingProvider).closeConnections);
    expect(ref.read(patchClashConfigProvider).mode, Mode.rule);
    core.confirmation!.complete();
    await switching;
    expect(ref.read(patchClashConfigProvider).mode, Mode.global);
    expect(ref.read(getSelectedProxyNameProvider('GLOBAL')), 'Servers');
    core.reject = true;
    await controller.changeMode(Mode.rule);
    expect(ref.read(patchClashConfigProvider).mode, Mode.global);
    core
      ..reject = false
      ..loseReply = true;
    await controller.changeMode(Mode.rule);
    expect(core.modeRequests.last['query'], true);
    expect(ref.read(patchClashConfigProvider).mode, Mode.rule);
    expect(ref.read(proxiesSelectorStateProvider).currentGroupName, 'Servers');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('cancelling the global location picker keeps rule mode',
      (tester) async {
    final core = _Core()..prompt = true;
    final (controller, ref) = await _mount(tester, core);
    final result = controller.changeMode(Mode.global);
    await tester.pumpAndSettle();
    expect(find.text(appLocalizations.chooseGlobalLocation), findsOneWidget);
    await tester.tap(find.text(appLocalizations.cancel));
    await tester.pumpAndSettle();
    await result;
    expect(ref.read(patchClashConfigProvider).mode, Mode.rule);
    expect(core.switches, isEmpty);
  });

  testWidgets(
      'an active global profile missing its route prompts once on reload',
      (tester) async {
    final core = _Core()..prompt = true;
    final (controller, ref) = await _mount(tester, core);
    ref
        .read(patchClashConfigProvider.notifier)
        .updateState((state) => state.copyWith(mode: Mode.global));
    await controller.updateGroups();
    await tester.pumpAndSettle();
    expect(find.text(appLocalizations.chooseGlobalLocation), findsOneWidget);
    await tester.tap(find.text(appLocalizations.cancel));
    await tester.pumpAndSettle();
    await controller.updateGroups();
    await tester.pumpAndSettle();
    expect(find.text(appLocalizations.chooseGlobalLocation), findsNothing);
    expect(core.modeRequests, hasLength(1));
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

  testWidgets('minimal diagnostics survive restarts without detailed logging',
      (tester) async {
    final core = _Core()
      ..probeTotals = {
        'ok': 3,
        'failed': 1,
        'warmOK': 2,
        'warmFailed': 1,
        'warmSkipped': 0,
        'private': 'secret-profile',
      };
    final (mounted, ref) = await _mount(tester, core);
    expect(ref.read(appSettingProvider).openLogs, isFalse);
    final original = debugPrint;
    final lines = <String>[];
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    try {
      await tester.runAsync(() async {
        // Keep the controller's setup queue in the same zone as file I/O.
        final controller = _Controller(mounted.context, ref)
          ..authorization = AuthorizeCode.none;
        await controller.restartCore().timeout(const Duration(seconds: 2));
        core.setupError = 'secret-profile';
        await expectLater(
            controller
                .restartCore(reason: CoreRestartReason.recovery)
                .timeout(const Duration(seconds: 2)),
            throwsStateError);
      });
    } finally {
      debugPrint = original;
    }
    expect(tester.takeException(), isNull, reason: '${core.events} $lines');
    final output = lines.join('\n');
    expect(
        output, contains('core restart reason=manual complete vpn=inactive'));
    expect(output, contains('core probes total ok=3 failed=1'));
    expect(output, contains('core restart reason=recovery failed'));
    expect(output, isNot(contains('secret-profile')));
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

  testWidgets('first import applies once without starting the VPN',
      (tester) async {
    final core = _Core();
    await _withSubscription(tester, core, (controller, ref, url) async {
      ref.read(currentProfileIdProvider.notifier).value = null;
      ref.read(profilesProvider.notifier).value = [];
      final applications = controller.profileApplications;
      await controller.addProfileFromUrlForSync(url);
      final profile = ref.read(profilesProvider).single;
      expect(ref.read(currentProfileIdProvider), profile.id);
      expect(core.setups.single.profileId, profile.id);
      expect(controller.profileApplications, applications);
      expect(ref.read(runTimeProvider), isNull);
    });
  });

  testWidgets(
      'import selects the new subscription once and keeps a running VPN online',
      (tester) async {
    final core = _Core();
    await _withSubscription(tester, core, (controller, ref, url) async {
      ref.read(runTimeProvider.notifier).value = 12345;
      await controller.applyProfile(silence: true);
      await controller.addProfileFromUrlForSync(url);
      final current = ref.read(currentProfileProvider)!;
      expect(current.id, isNot('test'));
      expect(current.url, url);
      expect(current.providerHeaders['announce'], 'New profile');
      expect((await preferences.getConfig())?.currentProfileId, current.id);
      expect(core.setups.map((setup) => setup.profileId), ['test', current.id]);
      expect(core.closeOnSwitch.last, isTrue);
      expect(core.appliedOperation, isNotEmpty);
      expect(controller.profileApplications, 1);
      expect(ref.read(runTimeProvider), 12345);
      expect(core.events, isNot(contains('restart')));
    });
  });

  testWidgets('rejected import restores the active profile, not the first one',
      (tester) async {
    final core = _Core();
    await _withSubscription(tester, core, (controller, ref, url) async {
      ref.read(runTimeProvider.notifier).value = 456;
      await controller.addProfile(
          const Profile(id: 'working', autoUpdateDuration: Duration(hours: 1)));
      await controller.applyProfile(silence: true);
      final applications = controller.profileApplications;
      core.setupError = 'rejected';
      await expectLater(
          controller.addProfileFromUrlForSync(url), throwsStateError);
      expect(ref.read(currentProfileIdProvider), 'working');
      expect(ref.read(profilesProvider).map((p) => p.id), ['test', 'working']);
      expect((await preferences.getConfig())?.currentProfileId, 'working');
      expect(ref.read(runTimeProvider), 456);
      expect(core.setups, hasLength(2));
      expect(controller.profileApplications, applications);
    });
  });

  testWidgets('import respects personal connection settings and leaves VPN off',
      (tester) async {
    final core = _Core();
    await _withSubscription(tester, core, (controller, ref, url) async {
      ref.read(appSettingProvider.notifier).value = const AppSettingProps(
          overrideProviderSettings: true, closeConnections: false);
      await controller.addProfileFromUrlForSync(url);
      expect(ref.read(currentProfileProvider)?.url, url);
      expect(ref.read(runTimeProvider), isNull);
      expect(core.closeOnSwitch, [false]);
    }, headers: {
      'gektusclashx-apply': 'managed',
      'gektusclashx-settings': 'close-connections:true',
    });
  });

  testWidgets('managed preference applies to the incoming profile only',
      (tester) async {
    final core = _Core();
    await _withSubscription(tester, core, (controller, ref, url) async {
      await controller.addProfileFromUrlForSync(url);
      expect(core.closeOnSwitch, [false]);
      expect(ref.read(appSettingProvider).closeConnections, isTrue);
      expect(ref.read(effectiveAppSettingProvider).closeConnections, isFalse);
      final subscription = ref.read(currentProfileProvider)!;
      ref.read(currentProfileIdProvider.notifier).value = 'test';
      await controller.applyProfile(silence: true);
      expect(core.closeOnSwitch, [false, true]);
      await controller.updateProfile(subscription, background: true);
      expect(ref.read(currentProfileIdProvider), 'test');
      expect(core.setups, hasLength(2));
    }, headers: {
      'gektusclashx-apply': 'managed',
      'gektusclashx-settings': 'close-connections:false',
    });
  });

  testWidgets(
      'failed resource preparation keeps the previous profile on restart',
      (tester) async {
    final core = _Core();
    final (controller, ref) = await _mount(tester, core);
    await tester.runAsync(() async {
      await controller.applyProfile(silence: true);
      await controller.addProfile(
          const Profile(id: 'second', autoUpdateDuration: Duration(hours: 1)));
      expect(ref.read(currentProfileIdProvider), 'second');
      core.setupError =
          'profile resource preparation: provider "ads-all" has no usable resource';
      await expectLater(
          controller.applyProfile(silence: true),
          throwsA(isA<ProfileResourceException>().having(
              controller.profileErrorMessage,
              'user message',
              appLocalizations.profileResourcesUnavailable)));
      expect(ref.read(currentProfileIdProvider), 'test');
      expect(ref.read(profilesProvider).map((p) => p.id), contains('second'));
      core.setupError = '';
      await controller.restartCore();
    });
    expect(tester.takeException(), isNull);
    expect(core.events.where((event) => event.startsWith('setup:')),
        ['setup:test:true', 'setup:second:true', 'setup:test:true']);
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
