import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/pages/home.dart';
import 'package:gektusclashx/pages/macos_window.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/card.dart';
import 'package:gektusclashx/views/proxies/tab.dart';
import 'package:gektusclashx/widgets/progress_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/news_test_app.dart';

class _Controller extends AppController {
  _Controller(super.context, super.ref);
  final changes = <(String, String)>[];
  int installs = 0;

  @override
  Future<void> installAppUpdate() async => installs++;

  @override
  void updateGroupsDebounce() {}

  @override
  Future<void> changeProxy(String groupName, String proxyName) async {
    changes.add((groupName, proxyName));
  }
}

void main() {
  setUpAll(() async {
    await system.isAndroidTV;
  });

  test('macOS icon catalogs contain both scales for each size', () async {
    for (final (catalog, sizes) in [
      ('TrayIcon.imageset', [18]),
      ('AppIcon.appiconset', [16, 32, 128, 256, 512]),
    ]) {
      final dir = 'macos/Runner/Assets.xcassets/$catalog';
      final manifest =
          jsonDecode(File('$dir/Contents.json').readAsStringSync());
      final isTray = catalog == 'TrayIcon.imageset';
      if (isTray) {
        expect(manifest['properties']['template-rendering-intent'], 'template');
      }
      final entries = manifest['images'] as List;
      for (final size in sizes) {
        for (final scale in [1, 2]) {
          final entry = entries.singleWhere((item) =>
              item['idiom'] == 'mac' &&
              item['scale'] == '${scale}x' &&
              (isTray || item['size'] == '${size}x$size'));
          final file = File("$dir/${entry['filename']}");
          final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
          final image = (await codec.getNextFrame()).image;
          expect((image.width, image.height), (size * scale, size * scale),
              reason: file.path);
          if (isTray) {
            final pixels = (await image.toByteData())!;
            final alpha = {
              for (var i = 3; i < pixels.lengthInBytes; i += 4)
                pixels.getUint8(i)
            };
            expect(alpha, containsAll([0, 255]), reason: file.path);
          }
          image.dispose();
          codec.dispose();
        }
      }
    }
  });

  for (final (brightness, scale, dpr) in [
    (Brightness.dark, 1.0, 2.0),
    (Brightness.light, 1.0, 1.0),
    (Brightness.light, 1.3, 1.0),
  ]) {
    testWidgets(
        'macOS popover ${brightness.name} at ${dpr}x, text scale $scale',
        (tester) async {
      initializeNewsTestState();
      SharedPreferences.setMockInitialValues(
          {'locations.tabHoldHintSeen': true});
      const size = Size(420, 640);
      const desktop = Size(1024, 720);
      final key = GlobalKey<NavigatorState>();
      const channel = StatusBarManager.windowChannel;
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      Future<Object?> send(String method, [Object? arguments]) {
        final result = Completer<Object?>();
        unawaited(messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method, arguments)),
          (data) => result.complete(channel.codec.decodeEnvelope(data!)),
        ));
        return result.future;
      }

      final font = FontLoader('GoogleSansFlex')
        ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'));
      await tester.runAsync(font.load);
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = desktop * dpr;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const profile = Profile(
          id: 'a',
          label: 'Gektus VPN',
          url: 'https://example.invalid/profile',
          autoUpdateDuration: Duration(hours: 1),
          currentGroupName: 'VPN',
          unfoldSet: {'VPN'},
          subscriptionInfo:
              SubscriptionInfo(total: 350000000000, download: 81000000000),
          providerHeaders: {
            'gektusclashx-servicename': 'Gektus VPN',
            'gektusclashx-servicelogo-direction': 'row',
            'gektusclashx-channel-url': 'https://example.invalid/channel',
            'gektusclashx-status-url': 'https://example.invalid/status'
          });
      globalState.config = const Config(
          themeProps: ThemeProps(), profiles: [profile], currentProfileId: 'a');
      const servers = [
        Proxy(name: 'Германия', type: 'Vless'),
        Proxy(name: 'Нидерланды', type: 'Vless'),
        Proxy(name: 'Россия (Балансировщик)', type: 'Vless'),
        Proxy(name: 'Финляндия', type: 'Vless')
      ];
      globalState.appState =
          globalState.appState.copyWith(viewSize: desktop, groups: [
        for (final group in [
          'VPN',
          'YouTube',
          'Telegram',
          'Discord',
          'Выбор оптимального сервера',
          'Резервный'
        ])
          Group(
              name: group,
              hidden: false,
              type: GroupType.Selector,
              all: servers,
              now: 'Германия')
      ]);
      _Controller? controller;
      final hasProfile = StateProvider<bool>((_) => true);
      await tester.pumpWidget(ProviderScope(
          overrides: [
            isAndroidTVProvider.overrideWith((_) async => false),
            startButtonSelectorStateProvider.overrideWith((ref) =>
                StartButtonSelectorState(
                    isInit: true,
                    hasProfile: ref.watch(hasProfile),
                    hasProxiesInit: true)),
            for (final (i, s) in servers.indexed)
              getDelayProvider(proxyName: s.name)
                  .overrideWith((_) => 38 + i * 12)
          ],
          child: MaterialApp(
              navigatorKey: key,
              theme: ThemeData(
                  useMaterial3: true,
                  fontFamily: 'GoogleSansFlex',
                  platform: TargetPlatform.macOS,
                  brightness: brightness,
                  colorScheme: ColorScheme.fromSeed(
                      seedColor: const Color(0xffaecc8b),
                      brightness: brightness),
                  progressIndicatorTheme: materialProgressTheme),
              locale: const Locale('ru'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate
              ],
              supportedLocales: AppLocalizations.delegate.supportedLocales,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: MacOSWindowHost(navigatorKey: key, child: child!)),
              home: Consumer(builder: (context, ref, _) {
                globalState.appController =
                    controller ??= _Controller(context, ref);
                globalState.measure =
                    Measure.of(context, MediaQuery.textScalerOf(context));
                return const HomePage();
              }))));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'ready');
      expect(calls.single.arguments, isFalse);
      expect(find.byKey(const ObjectKey(PageLabel.dashboard)), findsOneWidget);
      final container =
          ProviderScope.containerOf(key.currentContext!, listen: false);
      final preview = await tester.runAsync(() => send('preparePanel', true));
      expect(preview, isA<Uint8List>());
      expect(await send('preparePanel', false), isTrue);
      container.read(viewSizeProvider.notifier).value = size;
      tester.view.physicalSize = size * dpr;
      await send('showPanel');
      await tester.pumpAndSettle();
      expect(find.byKey(const ObjectKey(PageLabel.dashboard)), findsNothing);
      expect(find.byTooltip('Открыть приложение'), findsOneWidget);
      expect(find.text('Включить').hitTestable(), findsOneWidget);
      await tester.tap(find.byType(ProxyCard).at(1));
      await tester.pumpAndSettle();
      expect(controller!.changes, [('VPN', 'Нидерланды')]);
      await tester.drag(
          find.byType(ProxyCard).first, Offset(0, -2 * size.height));
      await tester.pumpAndSettle();
      final last = find.text('Резервный', findRichText: true);
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.getBottomLeft(last).dy,
          lessThan(tester.getTopLeft(find.text('Включить')).dy));
      controller!.appUpdateState.value = const AppUpdateState(
        release: {'tag_name': '1.0.0'},
        phase: AppUpdatePhase.readyToInstall,
      );
      await tester.pumpAndSettle();
      if (scale > 1) {
        await tester.tap(find.byTooltip('Установить'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Установить').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Установить'));
      expect(controller!.installs, 1);
      if (scale > 1) key.currentState!.pop();
      controller!.appUpdateState.value = null;
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Открыть приложение'));
      await tester.pump();
      expect(calls.last.method, 'showWindow');
      await send('hidePanel');
      container.read(viewSizeProvider.notifier).value = desktop;
      tester.view.physicalSize = desktop * dpr;
      await tester.pumpAndSettle();
      expect(find.byKey(const ObjectKey(PageLabel.dashboard)), findsOneWidget);
      expect(find.byTooltip('Открыть приложение'), findsNothing);
      expect(find.text('Включить').hitTestable(), findsOneWidget);
      expect(container.read(currentPageLabelProvider), PageLabel.dashboard);

      // The panel must not take over the main route even with a dialog open.
      unawaited(showDialog<void>(
        context: key.currentState!.overlay!.context,
        builder: (_) => const AlertDialog(title: Text('Main dialog')),
      ));
      await tester.pumpAndSettle();
      container
          .read(proxiesStyleSettingProvider.notifier)
          .updateState((state) => state.copyWith(type: ProxiesType.tab));
      container.read(viewSizeProvider.notifier).value = size;
      tester.view.physicalSize = size * dpr;
      await send('showPanel');
      await send('showPanel');
      await tester.pumpAndSettle();
      expect(find.byType(ProxiesTabView), findsOneWidget);
      expect(find.text('Main dialog'), findsNothing);
      await tester.tap(find.byTooltip('Действия с локациями'));
      await tester.pumpAndSettle();
      expect(find.text('Проверить все группы'), findsOneWidget);
      await send('hidePanel');
      await send('hidePanel');
      await tester.pumpAndSettle();
      expect(find.text('Main dialog'), findsOneWidget);
      expect(find.byType(ProxiesTabView), findsNothing);
      container.read(hasProfile.notifier).state = false;
      expect(await send('preparePanel', false), isFalse);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
