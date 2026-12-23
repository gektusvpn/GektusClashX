import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/pages/home.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';
import 'package:gektusclashx/views/proxies/card.dart';
import 'package:gektusclashx/views/proxies/proxies.dart';
import 'package:gektusclashx/widgets/tv_navigation_drawer.dart';

void main() {
  setUp(() async {
    await AppLocalizations.load(const Locale('en'));
    globalState.config = const Config(
      themeProps: ThemeProps(),
      appSetting: AppSettingProps(showLabel: true),
    );
    globalState.appState = AppState(
      version: 1,
      viewSize: const Size(500, 540),
      pageLabel: PageLabel.profiles,
      requests: FixedList(1),
      logs: FixedList(1),
      traffics: FixedList(1),
      totalTraffic: Traffic(),
    );
  });

  testWidgets('TV falls back from unavailable section, even at mobile width',
      (tester) async {
    tester.view.physicalSize = const Size(500, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const items = [
      NavigationItem(
        icon: Icon(Icons.home),
        label: PageLabel.dashboard,
        view: Center(child: Text('Home content')),
      ),
      NavigationItem(
        icon: Icon(Icons.settings),
        label: PageLabel.tools,
        view: Text('Settings content'),
      ),
    ];
    final container = ProviderContainer(overrides: [
      isAndroidTVProvider.overrideWith((ref) async => true),
      startButtonSelectorStateProvider.overrideWith((ref) =>
          const StartButtonSelectorState(
              isInit: true, hasProfile: true, hasProxiesInit: false)),
      currentNavigationsStateProvider
          .overrideWith((ref) => const NavigationItemsState(value: items)),
      currentProfileProvider.overrideWith((ref) => null),
    ]);
    await container.read(isAndroidTVProvider.future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        localizationsDelegates: [AppLocalizations.delegate],
        home: HomePage(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Home content'), findsOneWidget);
    expect(container.read(currentPageLabelProvider), PageLabel.dashboard);
    expect(find.byType(TVNavigationDrawer), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });

  testWidgets(
      'TV rail keeps VPN, enters active group and focuses the selected offscreen proxy',
      (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const profile = Profile(
      id: 'demo',
      label: 'Home',
      currentGroupName: 'Group 2',
      autoUpdateDuration: Duration(hours: 1),
      providerHeaders: {
        'support-email': 'help@example.com',
        'gektusclashx-channel-url': 'https://example.com'
      },
      subscriptionInfo: SubscriptionInfo(total: 100000, download: 24000),
    );
    globalState.config = const Config(
        themeProps: ThemeProps(),
        profiles: [profile],
        currentProfileId: 'demo');
    final servers =
        List.generate(60, (i) => Proxy(name: 'Server $i', type: 'Vless'));
    globalState.appState = globalState.appState.copyWith(
        pageLabel: PageLabel.dashboard,
        viewSize: const Size(960, 540),
        groups: List.generate(
            12,
            (i) => Group(
                name: 'Group $i',
                hidden: false,
                type: GroupType.Selector,
                all: servers,
                now: 'Server 58',
                fixed: 'Server 58')));
    const items = [
      NavigationItem(
          icon: Icon(Icons.home),
          label: PageLabel.dashboard,
          view: HeroConnect()),
      NavigationItem(
          icon: Icon(Icons.public),
          label: PageLabel.proxies,
          view: ProxiesView()),
      NavigationItem(
          icon: Icon(Icons.settings),
          label: PageLabel.tools,
          view: Center(child: Text('Settings page'))),
    ];
    final selectedName = StateProvider((ref) => 'Server 58');
    final container = ProviderContainer(overrides: [
      getSelectedProxyNameProvider('Group 2')
          .overrideWith((ref) => ref.watch(selectedName)),
      isAndroidTVProvider.overrideWith((_) async => true),
      startButtonSelectorStateProvider.overrideWith((_) =>
          const StartButtonSelectorState(
              isInit: true, hasProfile: true, hasProxiesInit: true)),
      currentNavigationsStateProvider
          .overrideWith((_) => const NavigationItemsState(value: items)),
    ]);
    await container.read(isAndroidTVProvider.future);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            localizationsDelegates: const [AppLocalizations.delegate],
            home: Consumer(builder: (context, ref, _) {
              globalState.measure = Measure.of(context, TextScaler.noScaling);
              globalState.appController = AppController(context, ref);
              return const HomePage();
            }))));
    await tester.pumpAndSettle();
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    String? focused() => FocusManager.instance.primaryFocus?.debugLabel;
    final rail = find.byType(TVNavigationDrawer);
    final before = tester.getRect(rail);
    expect(before.width, 244);
    expect(focused(), 'VPN connection action');
    expect(find.byIcon(Icons.support_agent_rounded), findsOneWidget);
    expect(
        find.byKey(const ValueKey('rail-connection-button')), findsOneWidget);
    await press(LogicalKeyboardKey.arrowUp);
    await press(LogicalKeyboardKey.arrowUp);
    expect(focused(), 'TV drawer: proxies');
    expect(container.read(currentPageLabelProvider), PageLabel.dashboard);
    await press(LogicalKeyboardKey.select);
    expect(tester.getRect(rail), before);
    expect(focused(), 'TV proxy tab: Group 2');
    await press(LogicalKeyboardKey.arrowUp);
    await press(LogicalKeyboardKey.arrowDown);
    expect(focused(), 'TV proxy tab: Group 2');
    await press(LogicalKeyboardKey.arrowRight);
    expect(focused(), 'TV proxy tab: Group 3');
    expect(container.read(proxiesSelectorStateProvider).currentGroupName,
        'Group 2');
    await press(LogicalKeyboardKey.arrowLeft);
    await press(LogicalKeyboardKey.arrowDown);
    final selected = FocusManager.instance.primaryFocus!.context!
        .findAncestorWidgetOfExactType<ProxyCard>();
    expect(selected?.proxy.name, 'Server 58');

    // A newly selected card must still route Up to the active tab, even if
    // another tab happens to be directly above the last column.
    await press(LogicalKeyboardKey.arrowRight);
    expect(
        FocusManager.instance.primaryFocus!.context!
            .findAncestorWidgetOfExactType<ProxyCard>()
            ?.proxy
            .name,
        'Server 59');
    container.read(selectedName.notifier).state = 'Server 59';
    await tester.pumpAndSettle();
    for (var row = 0; row < 20; row++) {
      await press(LogicalKeyboardKey.arrowUp);
    }
    expect(focused(), 'TV proxy tab: Group 2');
    await press(LogicalKeyboardKey.arrowDown);
    await press(LogicalKeyboardKey.arrowLeft);
    await press(LogicalKeyboardKey.arrowLeft);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(focused(), 'TV drawer: proxies');
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.arrowUp);
    await press(LogicalKeyboardKey.arrowRight);
    expect(container.read(currentPageLabelProvider), PageLabel.dashboard);
    expect(
        Focus.of(tester.element(find.text(AppLocalizations.current.update)))
            .hasFocus,
        isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });

  testWidgets('desktop rail starts extended with a menu toggle and no logo',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [isAndroidTVProvider.overrideWith((ref) async => false)],
      child: const MaterialApp(
        localizationsDelegates: [AppLocalizations.delegate],
        home: Scaffold(
          body: Row(children: [
            CommonNavigationBar(
              viewMode: ViewMode.desktop,
              currentIndex: 0,
              navigationItems: [
                NavigationItem(
                    icon: Icon(Icons.home),
                    label: PageLabel.dashboard,
                    view: SizedBox()),
              ],
            ),
          ]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(appName), findsNothing);
    expect(find.byIcon(Icons.menu_open_rounded), findsOneWidget);
    final rail = find.byType(CommonNavigationBar);
    expect(tester.getSize(rail).width, 216);
    await tester.tap(find.byTooltip('Collapse menu'));
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width, 88);
    expect(find.byType(TVNavigationDrawer), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
