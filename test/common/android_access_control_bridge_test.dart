import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/lib.dart';
import 'package:gektusclashx/common/file_logger.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/manager/message_manager.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/state.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _TestPaths extends PathProviderPlatform {
  _TestPaths(this.root);
  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
  @override
  Future<String?> getTemporaryPath() async => root;
  @override
  Future<String?> getDownloadsPath() async => root;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.gektus.clashx/service');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final originalPaths = PathProviderPlatform.instance;
  late Directory logs;
  late Map<String, dynamic> startOptions;
  late Map<String, dynamic> savedState;
  late String coreOptions;
  late Map<String, dynamic> routeProbe;
  late Map<String, dynamic> accessControlPatch;
  bool? probeResult;
  String? setupResponse;
  late String lastAction;
  var startCalls = 0;

  setUpAll(() async {
    logs = await Directory.systemTemp.createTemp('access-control-test-');
    PathProviderPlatform.instance = _TestPaths(logs.path);
  });

  tearDownAll(() async {
    await fileLogger.dispose();
    PathProviderPlatform.instance = originalPaths;
    await logs.delete(recursive: true);
  });

  setUp(() async {
    startCalls = 0;
    probeResult = true;
    setupResponse = null;
    coreOptions = '''
      {"includePackage":["provider.in"],"excludePackage":["provider.out"],
       "accessControl":{"enable":true,"mode":"acceptSelected","acceptList":["old"]},
       "mtu":1500}
    ''';
    globalState.config = const Config(
      themeProps: ThemeProps(),
      vpnProps: VpnProps(
        accessControl: AccessControl(
          mode: AccessControlMode.acceptSelected,
          acceptList: ['user.selected'],
        ),
      ),
    );
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'init':
          return '';
        case 'invokeAction':
          lastAction = call.arguments as String;
          return setupResponse;
        case 'getAndroidVpnOptions':
          return coreOptions;
        case 'start':
          startCalls++;
          final arguments = call.arguments as Map<Object?, Object?>;
          startOptions =
              jsonDecode(arguments['data']! as String) as Map<String, dynamic>;
          return 1;
        case 'hasAppRoutingChange':
          routeProbe =
              jsonDecode(call.arguments as String) as Map<String, dynamic>;
          return probeResult;
        case 'updateSavedAccessControl':
          accessControlPatch =
              jsonDecode(call.arguments as String) as Map<String, dynamic>;
          return true;
        case 'saveParams':
          final saveArguments = call.arguments as Map<Object?, Object?>;
          savedState = jsonDecode(saveArguments['state']! as String)
              as Map<String, dynamic>;
          return true;
        default:
          throw MissingPluginException(call.method);
      }
    });
    await ClashLib().preload();
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('UI start explicitly disables stale Go access control', () async {
    expect(await ClashLib().startVpn(), 1);
    expect(startOptions['includePackage'], ['provider.in']);
    expect(startOptions['excludePackage'], ['provider.out']);
    expect(startOptions['mtu'], 1500);
    expect(startOptions['accessControl'], containsPair('enable', false));
    expect(startOptions['accessControl'],
        containsPair('acceptList', ['user.selected']));
  });

  test('UI start and saved cold start both carry an enabled empty allowlist',
      () async {
    globalState.config = globalState.config.copyWith.vpnProps(
      accessControl: const AccessControl(
        enable: true,
        mode: AccessControlMode.acceptSelected,
      ),
    );
    await ClashLib().startVpn();
    await ClashLib().saveParamsForColdStart(
      initParams: const InitParams(homeDir: '/data', version: 1),
      setupParams: const SetupParams(config: {}, selectedMap: {}, testUrl: ''),
      state: globalState.getCoreState(),
    );
    final savedVpnProps = savedState['vpn-props'] as Map<String, dynamic>;
    expect(savedVpnProps['accessControl'], startOptions['accessControl']);
    expect(startOptions['accessControl'], containsPair('enable', true));
    expect(startOptions['accessControl'], containsPair('acceptList', isEmpty));
  });

  test('unreadable Go options do not reach native start', () async {
    for (final invalid in ['', 'null', '[]', '{']) {
      coreOptions = invalid;
      expect(await ClashLib().startVpn(), 0);
    }
    expect(startCalls, 0);
  });

  test('the probe sends canonical routes, provider lists and user policy',
      () async {
    coreOptions = '''
      {
        "includePackage":["working.app"],"excludePackage":["blocked.app"],
        "routeAddress":["::/0"],"ipv4":false,"ipv6":true,
        "dnsServerAddress":"fdfe:dcba:9876::2","mtu":1280,"stack":"Mixed"
      }
    ''';
    expect(await ClashLib().hasAppRoutingChange(), isTrue);
    expect(routeProbe['includePackage'], ['working.app']);
    expect(routeProbe['excludePackage'], ['blocked.app']);
    expect(routeProbe['routeAddress'], ['::/0']);
    expect(routeProbe['ipv4'], isFalse);
    expect(routeProbe['ipv6'], isTrue);
    expect(routeProbe['mtu'], 1280);
    expect(routeProbe['stack'], 'Mixed');
    expect(routeProbe['accessControl'], containsPair('enable', false));
    probeResult = null;
    expect(await ClashLib().hasAppRoutingChange(), isNull);
  });

  test('the saved setup preserves route exclusions, the bypass limit and MTU',
      () {
    const setup = SetupParams(
      config: {
        'tun': {
          'route-address': ['::/0'],
          'route-exclude-address': ['fe80::/10'],
          'mtu': 1400,
        },
      },
      androidRoutes: AndroidRouteSettings(
        ipv6: true,
        bypassInclude: ['2000::/3'],
      ),
      selectedMap: {},
      testUrl: '',
    );
    final saved = jsonDecode(jsonEncode(setup)) as Map<String, dynamic>;
    expect(SetupParams.fromJson(saved), setup);
    saved.remove('android-routes');
    expect(SetupParams.fromJson(saved).androidRoutes, isNull);

    final tun = Tun.fromJson({
      'route-exclude-address': ['10.0.0.0/8'],
    });
    expect(tun.toJson()['route-exclude-address'], ['10.0.0.0/8']);
  });

  test('a lost or malformed callback cannot confirm a profile setup', () async {
    const candidate = SetupParams(config: {}, selectedMap: {}, testUrl: '');
    for (final response in [null, '', 'malformed']) {
      setupResponse = response;
      expect(await ClashLib().setupConfig(candidate), isNotEmpty);
    }
  });

  test('connection cleanup is a live setup option, not a cold-start command',
      () async {
    const params = SetupParams(
        profileId: 'next', config: {}, selectedMap: {}, testUrl: '');
    for (final close in [true, false]) {
      await ClashLib().setupConfig(params, closeConnections: close);
      final action = jsonDecode(lastAction) as Map;
      final data = jsonDecode(action['data'] as String) as Map;
      expect(data['profile-id'], 'next');
      expect(data['close-connections'] ?? false, close);
    }
    expect(params.toJson(), isNot(contains('close-connections')));
  });

  test('access control can be persisted without sending a profile', () async {
    await ClashLib().updateSavedAccessControl();
    expect(accessControlPatch, containsPair('enable', false));
    expect(accessControlPatch.containsKey('config'), isFalse);
  });

  test('routing ignores sort, stale lists and package order', () {
    const enabled = AccessControl(
      enable: true,
      mode: AccessControlMode.acceptSelected,
      acceptList: ['a', 'b'],
    );
    expect(
      enabled.sameRoutingAs(enabled.copyWith(
        acceptList: ['b', 'a', 'b'],
        rejectList: ['a'],
        sort: AccessSortType.name,
      )),
      isTrue,
    );
    expect(enabled.sameRoutingAs(enabled.copyWith(acceptList: ['a'])), isFalse);
    expect(enabled.sameRoutingAs(enabled.copyWith(enable: false)), isFalse);
    expect(
      const AccessControl().sameRoutingAs(enabled.copyWith(enable: false)),
      isTrue,
    );
  });

  testWidgets('routing notices can be deduplicated and dismissed',
      (tester) async {
    final key = GlobalKey<MessageManagerState>();
    await tester.pumpWidget(MaterialApp(
      home: MessageManager(key: key, child: const SizedBox()),
    ));
    final notices = key.currentState!;
    unawaited(notices.message('Restart VPN', id: 'vpn'));
    await notices.message('Duplicate', id: 'vpn');
    await tester.pumpAndSettle();
    expect(find.text('Restart VPN'), findsOneWidget);
    expect(find.text('Duplicate'), findsNothing);
    notices.dismiss('vpn');
    await tester.pumpAndSettle();
    expect(find.text('Restart VPN'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });
}
