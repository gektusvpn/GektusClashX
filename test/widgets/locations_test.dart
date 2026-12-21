import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/clash/interface.dart';
import 'package:gektusclashx/common/measure.dart';
import 'package:gektusclashx/common/proxy_latency.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/card.dart';
import 'package:gektusclashx/views/proxies/common.dart';
import 'package:gektusclashx/views/proxies/providers.dart';
import 'package:gektusclashx/views/proxies/proxies.dart';
import 'package:gektusclashx/views/proxies/setting.dart';
import 'package:gektusclashx/widgets/scaffold.dart';
import 'package:gektusclashx/widgets/sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/news_test_app.dart';

class _Sources extends Fake implements ClashHandlerInterface {
  final updated = <String>[];

  @override
  Future<String> updateExternalProvider(String providerName) async {
    updated.add(providerName);
    return '';
  }

  @override
  String getExternalProvider(String externalProviderName) => '';
}

class _Controller extends AppController {
  _Controller(super.context, super.ref);

  @override
  void updateGroupsDebounce() {}

  final modes = <Mode>[];
  @override
  Future<void> changeMode(Mode mode) async {
    modes.add(mode);
  }

  final checks = <LatencyRequest>[];
  Completer<void>? pending;
  final changes = <(String, String)>[];

  @override
  Future<void> checkLatencies(Iterable<LatencyRequest> requests) async {
    checks.addAll(requests);
    await pending?.future;
  }

  @override
  Future<void> changeProxy(String groupName, String proxyName) async {
    changes.add((groupName, proxyName));
  }
}

const _servers = [
  Proxy(name: 'Europe', type: 'Vless'),
  Proxy(name: 'LTE', type: 'Vless'),
  Proxy(name: 'Direct', type: 'Direct'),
];

Future<_Controller> _mount(
  WidgetTester tester, {
  double width = 360,
  double rail = 0,
  double scale = 1,
  bool tabs = false,
  bool reduce = false,
  bool globalAllowed = true,
  GroupType type = GroupType.Selector,
  String? pin,
}) async {
  initializeNewsTestState();
  SharedPreferences.setMockInitialValues({'locations.tabHoldHintSeen': true});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 830);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  const profile = Profile(
      id: 'a',
      autoUpdateDuration: Duration(hours: 1),
      currentGroupName: 'First',
      unfoldSet: {'First'});
  globalState.config = Config(
      themeProps: const ThemeProps(),
      profiles: [
        if (globalAllowed)
          profile
        else
          profile.copyWith(
              providerHeaders: const {'gektusclashx-globalmode': 'false'}),
      ],
      currentProfileId: profile.id,
      proxiesStyle: ProxiesStyle(
          type: tabs ? ProxiesType.tab : ProxiesType.list,
          cardType: ProxyCardType.min));
  globalState.appState = globalState.appState.copyWith(
    pageLabel: PageLabel.proxies,
    viewSize: Size(width, 830),
    groups: [
      Group(
          name: 'First',
          hidden: false,
          type: type,
          all: _servers,
          now: 'Europe',
          fixed: pin),
      const Group(
          name: 'Second',
          hidden: false,
          type: GroupType.Selector,
          all: [Proxy(name: 'Backup', type: 'Vless')]),
      const Group(
          name: 'A long third group',
          hidden: false,
          type: GroupType.Selector,
          all: _servers),
    ],
  );
  _Controller? controller;
  await tester.pumpWidget(ProviderScope(
      overrides: [
        isAndroidTVProvider.overrideWith((_) async => false),
        getDelayProvider(proxyName: 'Europe').overrideWith((_) => 1256),
        getDelayProvider(proxyName: 'LTE').overrideWith((_) => 0),
      ],
      child: MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        theme: ThemeData(platform: TargetPlatform.android),
        home: Builder(
            builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      disableAnimations: reduce,
                      textScaler: TextScaler.linear(scale)),
                  child: Consumer(builder: (context, ref, _) {
                    globalState.appController =
                        controller ??= _Controller(context, ref);
                    globalState.measure =
                        Measure.of(context, MediaQuery.textScalerOf(context));
                    return Padding(
                        padding: EdgeInsets.only(left: rail),
                        child: const CommonScaffold(
                            disableBackground: true,
                            title: 'Locations',
                            body: ProxiesView()));
                  }),
                )),
      )));
  await tester.pumpAndSettle();
  return controller!;
}

void main() {
  test('compact titles preserve differences between cities and servers', () {
    expect(
        compactProxyTitles([
          '🇩🇪 Berlin | Test',
          '🇩🇪 Berlin | Main',
          '🇩🇪 Hamburg | Test',
          '🇩🇪 Hamburg | Backup',
          '🇩🇪 Backup',
        ]),
        {'🇩🇪 Berlin | Main': '🇩🇪 Main'});
  });

  testWidgets(
      'only remote sources update and missing metadata clears busy state',
      (tester) async {
    initializeNewsTestState();
    final core = _Sources();
    clashCore.clashInterface = core;
    final remote = ExternalProvider(
        name: 'rules',
        type: 'Rule',
        vehicleType: 'HTTP',
        count: 21,
        updateAt: DateTime.now());
    globalState.appState = globalState.appState.copyWith(providers: [
      remote,
      remote.copyWith(name: 'offline', vehicleType: 'File'),
    ]);
    await tester
        .pumpWidget(newsTestApp(child: Consumer(builder: (context, ref, _) {
      globalState.appController = _Controller(context, ref);
      return const ProvidersView();
    })));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLocalizations.current.updateAllProviders));
    await tester.pumpAndSettle();
    expect(core.updated, ['rules']);
    expect(find.byIcon(Icons.sync_rounded), findsNWidgets(2));
    await tester.tap(find.byTooltip('${AppLocalizations.current.sync} rules'));
    await tester.pumpAndSettle();
    expect(core.updated, ['rules', 'rules']);
  });

  testWidgets(
      'grid follows the space beside the rail across the old 600 dp jump',
      (tester) async {
    await _mount(tester, width: 600, rail: 216);
    final card = find.byType(ProxyCard).first;
    final initial = tester.getSize(card).width;
    tester.view.physicalSize = const Size(601, 830);
    await tester.pumpAndSettle();
    expect(tester.getSize(card).width, closeTo(initial, 1));
    tester.view.physicalSize = const Size(1100, 830);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(ProxyCard).at(2)).dy,
        tester.getTopLeft(card).dy);
  });

  for (final tabs in [true, false]) {
    testWidgets('large text preserves delay and labeled actions, tabs=$tabs',
        (tester) async {
      await _mount(tester, width: 320, scale: 1.6, tabs: tabs);
      final strings = AppLocalizations.current;
      final delay = find.text(strings.proxyLatencyValue(1256));
      expect(tester.renderObject<RenderParagraph>(delay).didExceedMaxLines,
          isFalse);
      expect(
          tester.getSize(find.byType(ProxyCard).first).width, greaterThan(250));
      expect(tester.widget<Text>(find.text('…')).semanticsLabel,
          strings.testingProxyLatency);
      expect(find.byTooltip(strings.locationActions), findsOneWidget);
      if (tabs) {
        expect(find.byTooltip(strings.allProxyGroups), findsOneWidget);
      } else {
        final group = find.text('First', findRichText: true).first;
        expect(tester.renderObject<RenderParagraph>(group).constraints.maxWidth,
            greaterThanOrEqualTo(250));
        expect(tester.renderObject<RenderParagraph>(group).didExceedMaxLines,
            isFalse);
      }
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [360.0, 1100.0]) {
    testWidgets('switching routing mode needs an explicit choice at $width',
        (tester) async {
      final controller =
          await _mount(tester, width: width, rail: width >= 1100 ? 216 : 0);
      final strings = AppLocalizations.current;
      final container =
          ProviderScope.containerOf(tester.element(find.byType(ProxiesView)));
      expect(find.text(strings.rule), findsNothing);
      expect(find.text(strings.global), findsNothing);
      Future<void> openPicker() async {
        await tester.tap(find.byTooltip(strings.locationActions));
        await tester.pumpAndSettle();
        expect(find.text(strings.global), findsNothing);
        final actions = find.byType(MenuItemButton);
        expect(
            find.descendant(
                of: actions.last, matching: find.text(strings.settings)),
            findsOneWidget);
        expect(
            tester.getTopLeft(actions.last).dy -
                tester
                    .getBottomLeft(actions.at(actions.evaluate().length - 2))
                    .dy,
            greaterThan(0));
        await tester.tap(find.text(strings.action_mode));
        await tester.pumpAndSettle();
        final choices = find.byType(RadioListTile<Mode>);
        expect(
            tester.getTopLeft(choices.last).dy -
                tester.getBottomLeft(choices.first).dy,
            6);
        expect(find.text(strings.globalModeDescription), findsOneWidget);
        expect(find.text(strings.ruleModeDescription), findsOneWidget);
      }

      await openPicker();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(controller.modes, isEmpty);
      await openPicker();
      await tester.tap(find.text(strings.global));
      await tester.pumpAndSettle();
      expect(controller.modes, [Mode.global]);
      // The shortcut only appears after the core acknowledges the new mode.
      expect(find.byIcon(Icons.public), findsNothing);
      container
          .read(patchClashConfigProvider.notifier)
          .updateState((config) => config.copyWith(mode: Mode.global));
      await tester.pumpAndSettle();
      await tester.tap(width >= 1100
          ? find.text(strings.global)
          : find.byTooltip('${strings.action_mode} (${strings.global})'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.rule));
      await tester.pumpAndSettle();
      expect(controller.modes, [Mode.global, Mode.rule]);
      container
          .read(patchClashConfigProvider.notifier)
          .updateState((config) => config.copyWith(mode: Mode.rule));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.public), findsNothing);
    });
  }

  testWidgets('provider can hide mode switching from location actions',
      (tester) async {
    await _mount(tester, globalAllowed: false);
    final strings = AppLocalizations.current;
    await tester.tap(find.byTooltip(strings.locationActions));
    await tester.pumpAndSettle();
    expect(find.text(strings.settings), findsOneWidget);
    expect(find.text(strings.action_mode), findsNothing);
  });

  testWidgets(
      'latency tooltip is short and its accessible label names the group',
      (tester) async {
    await _mount(tester);
    final strings = AppLocalizations.current;
    expect(find.byTooltip(strings.testProxyLatency), findsNWidgets(3));
    expect(find.bySemanticsLabel(strings.proxyGroupDelay('First')),
        findsOneWidget);
  });

  testWidgets('current group action measures only the visible tab',
      (tester) async {
    final controller = await _mount(tester, tabs: true);
    final strings = AppLocalizations.current;
    await tester.drag(
        find.byType(ProxyCard).hitTestable().first, const Offset(-280, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.locationActions));
    await tester.pumpAndSettle();
    expect(find.text(strings.testAllDelay), findsOneWidget);
    await tester.tap(find.text(strings.testCurrentGroup));
    await tester.pumpAndSettle();
    expect(controller.checks.map((e) => e.name), ['Backup']);
  });

  for (final width in [360.0, 1100.0]) {
    testWidgets('location settings at $width use an adaptive route',
        (tester) async {
      await _mount(tester, width: width);
      final strings = AppLocalizations.current;
      await tester.tap(find.byTooltip(strings.locationActions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.settings));
      await tester.pumpAndSettle();
      expect(find.byType(ProxiesSetting), findsOneWidget);
      expect(
          tester
              .widget<AdaptiveSheetScaffold>(find.byType(AdaptiveSheetScaffold))
              .type,
          width == 360 ? SheetType.page : SheetType.sideSheet);
      expect(
          find.descendant(
              of: find.byType(ProxiesSetting),
              matching: find.byType(ProxyCardContent)),
          findsNothing);
      await tester.tap(find.byType(width == 360 ? BackButton : CloseButton));
      await tester.pumpAndSettle();
      expect(find.byType(ProxiesSetting), findsNothing);
    });

    for (final tabs in [false, true]) {
      testWidgets(
          'all-group check keeps cards stationary at $width, tabs=$tabs',
          (tester) async {
        final controller = await _mount(tester, width: width, tabs: tabs);
        final pending = controller.pending = Completer<void>();
        final strings = AppLocalizations.current;
        final card = find.byType(ProxyCard).hitTestable().first;
        final before = tester.getRect(card);
        await tester.tap(find.byTooltip(strings.locationActions));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.testAllDelay));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(tester.getRect(card), before);
        pending.complete();
        await tester.pumpAndSettle();
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(tester.getRect(card), before);
      });
    }
  }

  testWidgets('testing all groups preserves the expansion set', (tester) async {
    final controller = await _mount(tester);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(ProxiesView)));
    await tester.tap(find.byTooltip(AppLocalizations.current.locationActions));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLocalizations.current.testAllDelay));
    await tester.pumpAndSettle();
    expect(controller.checks.map((e) => e.name), contains('Backup'));
    expect(container.read(unfoldSetProvider), {'First'});
  });

  testWidgets(
      'both horizontal gestures on a card change tabs without a latency check',
      (tester) async {
    final controller = await _mount(tester, tabs: true);
    final page = tester.widget<PageView>(find.byType(PageView)).controller!;
    for (final direction in [-1, 1]) {
      await tester.drag(find.byType(ProxyCard).hitTestable().first,
          Offset(280.0 * direction, 0));
      await tester.pumpAndSettle();
      expect(page.page, direction < 0 ? 1 : 0);
    }
    expect(controller.checks, isEmpty);
    await tester.longPress(find.byType(ProxyCard).hitTestable().first);
    await tester.pumpAndSettle();
    expect(
        find.text(AppLocalizations.current.testProxyLatency), findsOneWidget);
  });

  testWidgets('a confirmed pin has a distinct automatic mode action',
      (tester) async {
    final controller =
        await _mount(tester, type: GroupType.Fallback, pin: 'Europe');
    expect(find.text(AppLocalizations.current.proxyPinned), findsOneWidget);
    await tester.tap(find.text(AppLocalizations.current.proxyRestoreAuto));
    await tester.pumpAndSettle();
    expect(controller.changes, [('First', '')]);
  });

  testWidgets('a read-only group offers details without a selection request',
      (tester) async {
    final controller = await _mount(tester, type: GroupType.LoadBalance);
    expect(
        find.text(AppLocalizations.current.proxyGroupReadOnly), findsOneWidget);
    await tester.tap(find.byType(ProxyCard).first);
    await tester.pumpAndSettle();
    expect(controller.changes, isEmpty);
    expect(
        find.text(AppLocalizations.current.testProxyLatency), findsOneWidget);
  });

  testWidgets('reduced motion hides group contents immediately',
      (tester) async {
    await _mount(tester, reduce: true);
    await tester
        .tap(find.byTooltip(AppLocalizations.current.collapseProxyGroup));
    await tester.pump();
    expect(find.byType(ProxyCard), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
