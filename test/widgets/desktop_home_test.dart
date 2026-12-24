import 'dart:async';
import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/notify/views.dart';
import 'package:gektusclashx/pages/home.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/services/news/feed.dart';
import 'package:gektusclashx/services/news/repository.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/dashboard/dashboard.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';
import 'package:gektusclashx/views/news/news.dart';
import 'package:gektusclashx/views/profiles/profile_switcher.dart';
import 'package:gektusclashx/widgets/download_progress.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/scaffold.dart';

import '../fixtures/news_feed.dart';
import '../support/news_test_app.dart';

class _TestConnectionController extends AppController {
  _TestConnectionController(BuildContext context, this.ref)
      : super(context, ref);

  final WidgetRef ref;
  int updateDownloads = 0;
  int updateInstalls = 0;

  @override
  Future<void> openAppUpdateDownload() async => updateDownloads++;

  @override
  Future<void> downloadAndroidAppUpdate() async => updateDownloads++;

  @override
  Future<void> installAndroidAppUpdate() async => updateInstalls++;

  @override
  Future<void> updateStatus(bool isStart, {bool startup = false}) async {
    ref.read(runTimeProvider.notifier).value = isStart ? 0 : null;
  }
}

class _CoverFeedRepository extends NewsFeedRepository {
  @override
  Stream<NewsFeedResult> watch(String url, {bool refresh = false}) async* {
    final xml = sampleNewsFeed.replaceFirst(
      '<guid>post-2</guid>',
      '<guid>post-2</guid>'
          '<enclosure url="https://news.example/cover.jpg" type="image/jpeg"/>',
    );
    yield NewsFeedResult(NewsFeed.parse(xml, Uri.parse(url)));
  }
}

const _navigation = NavigationItemsState(value: [
  NavigationItem(
    icon: Icon(Icons.home_rounded),
    label: PageLabel.dashboard,
    view: DashboardView(),
  ),
  NavigationItem(
    icon: Icon(Icons.travel_explore_rounded),
    label: PageLabel.proxies,
    view: Center(child: Text('Locations content')),
  ),
  NavigationItem(
    icon: Icon(Icons.settings_rounded),
    label: PageLabel.tools,
    view: Center(child: Text('Settings content')),
  ),
]);

Future<ProviderContainer> _pumpHome(
  WidgetTester tester,
  Size size, {
  Brightness brightness = Brightness.light,
  TextScaler? textScaler,
  String subscriptionUrl = '',
  bool withBackground = false,
  bool withNews = true,
  bool withPlan = false,
  bool withNotifications = false,
}) async {
  globalState.appState = globalState.appState.copyWith(viewSize: size);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(newsTestApp(
    brightness: brightness,
    textScaler: textScaler,
    subscriptionUrl: subscriptionUrl,
    repository: _CoverFeedRepository(),
    withNews: withNews,
    watchSubscriptionInfo: withPlan
        ? (_) => SubscriptionInfo(
            total: 100,
            download: 20,
            expire: DateTime.now()
                    .add(const Duration(days: 30))
                    .millisecondsSinceEpoch ~/
                1000)
        : null,
    extraHeaders: {
      if (withPlan) 'gektusclashx-buyplan': 'https://news.example/plan',
      if (withBackground)
        'gektusclashx-background': 'https://news.example/bg.png',
      'gektusclashx-servicelogo-direction': 'row',
      'gektusclashx-channel-url': 'https://news.example/channel',
      'gektusclashx-status-url': 'https://news.example/status',
    },
    overrides: [
      navigationsStateProvider.overrideWith((ref) => _navigation),
      if (withNotifications)
        notifyProvider.overrideWith(
            (ref) => NotifyController()..source = 'https://localhost/feed'),
    ],
    child: Consumer(builder: (context, ref, _) {
      globalState.appController = _TestConnectionController(context, ref);
      return const HomePage();
    }),
  ));
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(HomePage)));
}

Future<void> _resize(
    WidgetTester tester, ProviderContainer container, Size size) async {
  tester.view.physicalSize = size;
  // The production viewport provider receives a post-frame size update.
  await tester.pump();
  container.read(viewSizeProvider.notifier).value = size;
  await tester.pumpAndSettle();
}

Finder _linksCard() => find
    .ancestor(
      of: find.text('Ссылки'),
      matching: find.byWidgetPredicate((widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).borderRadius != null),
    )
    .first;

Finder _subscriptionCard() => find
    .ancestor(
      of: find.byType(LinearProgressIndicator),
      matching: find.byWidgetPredicate((widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).borderRadius ==
              BorderRadius.circular(20)),
    )
    .first;

void main() {
  setUpAll(() async {
    await system.isAndroidTV;
  });
  setUp(initializeNewsTestState);

  for (final size in [const Size(320, 740), const Size(1200, 840)]) {
    testWidgets('bell follows the profile, separately from support at $size',
        (tester) async {
      await _pumpHome(tester, size, withNews: false, withNotifications: true);
      final profile = tester.getRect(find.byType(ProfileSwitcherButton));
      final bell = tester.getRect(find.byType(NotificationBell));
      final support = tester.getRect(find.byIcon(Icons.support_agent_rounded));
      expect(bell.left - profile.right, inInclusiveRange(0, 8));
      expect(bell.center.dy, profile.center.dy);
      expect(bell.right, lessThan(support.left));
      await tester.tap(find.byType(NotificationBell));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationCenter), findsOneWidget);
      expect(find.textContaining('localhost'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(360, 780), const Size(1200, 840)]) {
    testWidgets('initial profile preparation replaces the entire home at $size',
        (tester) async {
      await _pumpHome(tester, size, withNews: false, withPlan: true);
      final operation = Completer<void>();
      final loading = globalState.homeScaffoldKey.currentState!.loadingRun(
          () => operation.future,
          pageLoadingLabel: appLocalizations.preparingProfile,
          rethrowError: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final spinner = find.byType(ExpressiveLoadingIndicator);
      expect(
          tester.getCenter(spinner), tester.getCenter(find.byType(HomePage)));
      expect(find.bySemanticsLabel(appLocalizations.preparingProfile),
          findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(ProfileSwitcherButton), findsNothing);
      expect(find.byType(HomeActionArea), findsNothing);
      expect(find.byType(CommonNavigationBar), findsNothing);
      expect(find.byType(DashboardView), findsNothing);
      operation.complete();
      await loading;
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSwitcherButton), findsOneWidget);
      expect(find.byType(CommonNavigationBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('copy confirmation keeps a readable width beside desktop rail',
      (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await _pumpHome(tester, const Size(1200, 840),
        subscriptionUrl: 'https://example.invalid/profile');
    await tester.tap(find.byTooltip('Копировать ссылку'));
    await tester.pumpAndSettle();
    final message = find.text('Ссылка подписки скопирована в буфер обмена');
    expect(tester.getSize(message).width, greaterThan(250));
    expect(tester.getSize(message).height, lessThan(80));
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'compact bar distinguishes the selected destination ($brightness)',
        (tester) async {
      await _pumpHome(
        tester,
        const Size(400, 900),
        brightness: brightness,
      );
      final bar = find.byType(NavigationBar);
      final theme = Theme.of(tester.element(bar));
      final colors = theme.colorScheme;
      const destinations = [
        ('Главная', Icons.home_outlined, Icons.home_rounded),
        ('Локации', Icons.explore_outlined, Icons.explore_rounded),
        ('Настройки', Icons.settings_outlined, Icons.settings_rounded),
      ];

      Finder tabLabel(String label) =>
          find.descendant(of: bar, matching: find.text(label));

      for (final (selectedIndex, (label, _, _)) in destinations.indexed) {
        if (selectedIndex > 0) {
          await tester.tap(tabLabel(label));
          await tester.pumpAndSettle();
        }

        final indicators = tester
            .widgetList<NavigationIndicator>(
              find.descendant(
                  of: bar, matching: find.byType(NavigationIndicator)),
            )
            .toList();
        for (final (index, (name, outlined, filled)) in destinations.indexed) {
          final selected = index == selectedIndex;
          final icon = find.descendant(
              of: bar, matching: find.byIcon(selected ? filled : outlined));
          expect(icon, findsOneWidget);
          expect(IconTheme.of(tester.element(icon)).color,
              selected ? colors.onSecondaryContainer : colors.onSurfaceVariant);
          final style = tester.widget<Text>(tabLabel(name)).style!;
          expect(style.color,
              selected ? colors.secondary : colors.onSurfaceVariant);
          expect(style.fontWeight, theme.textTheme.labelMedium!.fontWeight);
          expect(indicators[index].color, colors.secondaryContainer);
          expect(indicators[index].animation.value, selected ? 1.0 : 0.0);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [400.0, 760.0]) {
    testWidgets(
        'navigation icons animate only on selection at ${width.toInt()} dp',
        (tester) async {
      await _pumpHome(tester, Size(width, 900));

      Finder tab(PageLabel label) => find.descendant(
            of: find.byType(CommonNavigationBar),
            matching: find.byKey(ValueKey(label)),
          );

      Finder motion(Finder tab) => find.descendant(
            of: tab,
            matching: find.byWidgetPredicate(
              (widget) => widget is Transform && !widget.transform.isIdentity(),
            ),
          );

      final home = tab(PageLabel.dashboard);
      expect(motion(home), findsNothing);
      if (width >= 600) {
        final element = tester.element(home);
        await tester.tap(find.byTooltip('Развернуть меню'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 110));
        expect(tester.element(home), same(element));
        expect(motion(home), findsNothing);
        await tester.pumpAndSettle();
      }

      for (final (label, outlined, filled) in [
        (PageLabel.proxies, Icons.explore_outlined, Icons.explore_rounded),
        (PageLabel.tools, Icons.settings_outlined, Icons.settings_rounded),
        (PageLabel.dashboard, Icons.home_outlined, Icons.home_rounded),
      ]) {
        final destination = tab(label);
        final element = tester.element(destination);
        await tester.tap(destination);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.element(destination), same(element));
        expect(motion(destination), findsOneWidget);
        expect(
            find.descendant(of: destination, matching: find.byIcon(outlined)),
            findsOneWidget);
        expect(find.descendant(of: destination, matching: find.byIcon(filled)),
            findsOneWidget);

        await tester.pumpAndSettle();
        expect(motion(destination), findsNothing);
        expect(
            find.descendant(of: destination, matching: find.byIcon(outlined)),
            findsNothing);
        await tester.tap(destination);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(motion(destination), findsNothing);
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('reduced motion settles navigation icons immediately',
      (tester) async {
    final platform = tester.binding.platformDispatcher;
    addTearDown(platform.clearAccessibilityFeaturesTestValue);
    await _pumpHome(tester, const Size(400, 900));
    final bar = find.byType(NavigationBar);
    Finder icon(IconData data) =>
        find.descendant(of: bar, matching: find.byIcon(data));

    await tester.tap(icon(Icons.explore_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(icon(Icons.explore_outlined), findsOneWidget);

    platform.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    expect(icon(Icons.explore_outlined), findsNothing);
    expect(icon(Icons.explore_rounded), findsOneWidget);

    await tester.tap(icon(Icons.settings_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(icon(Icons.settings_outlined), findsNothing);
    expect(icon(Icons.settings_rounded), findsOneWidget);
    await tester.pumpAndSettle();
  });

  for (final width in [400.0, 900.0]) {
    testWidgets('settings preserves the page fade with wallpaper at $width dp',
        (tester) async {
      final container =
          await _pumpHome(tester, Size(width, 900), withBackground: true);
      expect(container.read(backgroundUrlProvider), isNotNull);
      final page = find.byType(PageView);
      final state = tester.state(page);
      final fade =
          find.ancestor(of: page, matching: find.byType(FadeTransition)).first;
      for (final label in [
        PageLabel.tools,
        PageLabel.proxies,
        PageLabel.tools,
        PageLabel.dashboard
      ]) {
        container.read(currentPageLabelProvider.notifier).value = label;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 45));
        final bar = find
            .descendant(
                of: find.byKey(globalState.homeScaffoldKey),
                matching: find.byType(AppBar))
            .first;
        final material =
            find.descendant(of: bar, matching: find.byType(Material)).first;
        final surface = tester.widget<Material>(material);
        expect(surface.color?.a, label == PageLabel.tools ? 1.0 : 0.0);
        expect(tester.state(page), same(state));
        expect(tester.widget<FadeTransition>(fade).opacity.value,
            inExclusiveRange(0, 1));
        await tester.pumpAndSettle();
        expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
        expect(find.text('Settings content'),
            label == PageLabel.tools ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('main sections fade in place at ${width.toInt()} dp',
        (tester) async {
      final container = await _pumpHome(tester, Size(width, 900));
      final page = find.byType(PageView);
      final fade =
          find.ancestor(of: page, matching: find.byType(FadeTransition)).first;
      double opacity() => tester.widget<FadeTransition>(fade).opacity.value;
      final subscription = find.text('Подписка');
      final position = tester.getTopLeft(subscription);
      final nav = find.byType(CommonNavigationBar);
      await tester
          .tap(find.descendant(of: nav, matching: find.text('Настройки')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(subscription).dx, position.dx);
      expect(find.text('Settings content'), findsNothing);

      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      expect(find.text('Settings content'), findsOneWidget);
      expect(find.text('Locations content'), findsNothing);
      expect(
          tester
              .widget<CommonScaffold>(find.byKey(globalState.homeScaffoldKey))
              .disableBackground,
          isTrue);
      expect(opacity(), lessThan(1));
      await tester.pumpAndSettle();
      expect(opacity(), 1);

      final platform = tester.binding.platformDispatcher;
      addTearDown(platform.clearAccessibilityFeaturesTestValue);
      platform.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      container.read(currentPageLabelProvider.notifier).value =
          PageLabel.dashboard;
      await tester.pump();
      expect(subscription, findsOneWidget);
      expect(opacity(), 1);
      await tester.pump(const Duration(milliseconds: 50));
      expect(opacity(), 1);

      if (width >= 840) {
        await tester.tap(find.byTooltip('Свернуть меню'));
        await tester.pump();
        expect(tester.getSize(nav).width, 88);
      }

      platform.clearAccessibilityFeaturesTestValue();
      await tester.pump();
      container.read(appSettingProvider.notifier).updateState(
          (state) => state.copyWith(motionMode: AppMotionMode.reduced));
      container.read(currentPageLabelProvider.notifier).value = PageLabel.tools;
      await tester.pump();
      expect(find.text('Settings content'), findsOneWidget);
      expect(opacity(), 1);
    });
  }

  testWidgets(
      'reduced motion interrupts a fade and selects the latest destination',
      (tester) async {
    final container = await _pumpHome(tester, const Size(1080, 850));
    final page = container.read(currentPageLabelProvider.notifier);
    final fade = find
        .ancestor(
            of: find.byType(PageView), matching: find.byType(FadeTransition))
        .first;
    page.value = PageLabel.tools;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 45));
    expect(tester.widget<FadeTransition>(fade).opacity.value,
        inExclusiveRange(0, 1));
    final platform = tester.binding.platformDispatcher;
    addTearDown(platform.clearAccessibilityFeaturesTestValue);
    platform.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    page.value = PageLabel.proxies;
    await tester.pump();
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    await tester.pumpAndSettle();
    expect(find.text('Locations content'), findsOneWidget);
    expect(find.text('Settings content'), findsNothing);
  });

  testWidgets('without news, the dashboard centers its single column',
      (tester) async {
    await _pumpHome(tester, const Size(1100, 740), withNews: false);
    final viewport = tester
        .getRect(find.byKey(const PageStorageKey('wide-dashboard-scroll')));
    expect(find.byType(NewsCard), findsNothing);
    for (final card in [_subscriptionCard(), _linksCard()]) {
      final bounds = tester.getRect(card);
      expect(bounds.center.dx, viewport.center.dx);
      expect(bounds.width, 620);
    }
  });

  for (final size in [const Size(540, 320), const Size(320, 640)]) {
    testWidgets(
        'short or narrow window keeps subscription and update reachable at $size',
        (tester) async {
      await _pumpHome(tester, size,
          withPlan: true, textScaler: const TextScaler.linear(2));
      final controller = globalState.appController as _TestConnectionController;
      const release = {'tag_name': 'v0.6.0'};
      controller.appUpdateState.value = AppUpdateState.available(release);
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(HomeActionArea));
      final scroll = find.byKey(const PageStorageKey('dashboard-scroll'));
      final position = tester
          .state<ScrollableState>(find
              .descendant(of: scroll, matching: find.byType(Scrollable))
              .first)
          .position;
      for (final name in ['Обновить', 'Продлить']) {
        final target = find.text(name);
        final offset = position.pixels +
            tester.getCenter(target).dy -
            (tester.getTopLeft(scroll).dy + bar.top) / 2;
        position.jumpTo(offset.clamp(0, position.maxScrollExtent));
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
      }
      await tester.tap(find.byType(RailUpdateAction));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      controller.appUpdateState.value = const AppUpdateState(
          release: release,
          phase: AppUpdatePhase.failed,
          failure: AppUpdateFailure.downloadFailed);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Повторить'));
      expect(find.text('Повторить').hitTestable(), findsOneWidget);
      controller.appUpdateState.value = const AppUpdateState(
          release: release, phase: AppUpdatePhase.readyToInstall);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Установить'));
      await tester.tap(find.text('Установить'));
      expect(controller.updateInstalls, 1);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(320, 640), const Size(840, 600)]) {
    testWidgets(
        'large text keeps the full VPN action and localized days at $size',
        (tester) async {
      final container =
          await _pumpHome(tester, size, textScaler: const TextScaler.linear(2));
      container.read(runTimeProvider.notifier).value =
          const Duration(days: 12, hours: 4, minutes: 32).inMilliseconds;
      await tester.pumpAndSettle();
      final label = find.text('Выключить');
      final timer = find.text('12 д. 04:32:00');
      expect(tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
          isFalse);
      expect(tester.getRect(timer).bottom, lessThan(tester.getRect(label).top));
      expect(label.hitTestable(), findsOneWidget);
    });
  }

  testWidgets('compact VPN timer is trailing aligned and localizes days',
      (tester) async {
    final container = await _pumpHome(
      tester,
      const Size(520, 900),
    );
    final action = find.byType(HomeActionArea);
    final connect =
        find.descendant(of: action, matching: find.text('Включить'));
    final labelStyle = tester.widget<Text>(connect).style!;
    await tester.tap(connect);
    await tester.pumpAndSettle();

    final button =
        find.descendant(of: action, matching: find.byType(FilledButton));
    final disconnect =
        find.descendant(of: button, matching: find.text('Выключить'));
    expect(tester.widget<Text>(disconnect).style!.fontWeight,
        labelStyle.fontWeight);
    expect(
        tester.widget<Text>(disconnect).style!.fontSize, labelStyle.fontSize);
    final right = tester.getRect(find.text('00:00:00')).right;
    expect(tester.getRect(button).right - right, lessThanOrEqualTo(24));

    for (final days in [1, 32]) {
      container.read(runTimeProvider.notifier).value =
          Duration(days: days, hours: 1, minutes: 2, seconds: 3).inMilliseconds;
      await tester.pump();
      final timer = find.text('$days д. 01:02:03');
      expect(tester.getRect(timer).right, closeTo(right, 0.01));
      expect(tester.getRect(timer).left,
          greaterThan(tester.getRect(disconnect).right));
    }
    expect(tester.takeException(), isNull);
  });

  for (final install in [false, true]) {
    testWidgets(
        'rail explains failed update before recovery (install: $install)',
        (tester) async {
      await _pumpHome(tester, const Size(1080, 850));
      final controller = globalState.appController as _TestConnectionController;
      controller.appUpdateState.value = AppUpdateState(
        release: const {'tag_name': 'v1.0.1'},
        phase: AppUpdatePhase.failed,
        failure: install
            ? AppUpdateFailure.permissionDenied
            : AppUpdateFailure.downloadFailed,
        apk: install ? File('fixture.apk') : null,
      );
      await tester.pumpAndSettle();
      final error = install ? 'Ошибка установки' : 'Ошибка загрузки';
      final action = install ? 'Установить' : 'Повторить';
      final details = find.byTooltip('$error. Показать подробности');
      expect(find.text(error), findsOneWidget);
      expect(find.text(action), findsNothing);
      await tester.tap(find.byTooltip('Свернуть меню'));
      await tester.pumpAndSettle();
      expect(find.text(error), findsNothing);
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(controller.updateDownloads + controller.updateInstalls, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.byTooltip('Развернуть меню'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(error));
      await tester.pumpAndSettle();
      expect(find.text(action), findsOneWidget);
      await tester.tap(find.text(action));
      expect(controller.updateDownloads, install ? 0 : 1);
      expect(controller.updateInstalls, install ? 1 : 0);
      await tester.pumpAndSettle();
    });
  }

  testWidgets(
      'the rail offers the app update and moves the VPN action above tabs',
      (tester) async {
    final container = await _pumpHome(tester, const Size(1080, 850));
    final controller = globalState.appController as _TestConnectionController;
    final fab = find.byType(FloatingActionButton);
    final location = find.byIcon(Icons.explore_outlined);
    final connection = tester.element(fab);
    const release = {'tag_name': 'v0.6.0'};
    expect(
        tester.getRect(fab).top, greaterThan(tester.getRect(location).bottom));

    controller.appUpdateState.value = AppUpdateState.available(release);
    await tester.pumpAndSettle();
    final update = find.byType(RailUpdateAction);
    final button =
        find.descendant(of: update, matching: find.byType(IconButton));
    expect(tester.getSize(button), const Size(184, 56));
    expect(find.byTooltip('Новая версия v0.6.0'), findsOneWidget);
    expect(find.text('Новая версия'), findsOneWidget);
    expect(find.text('Доступна новая версия:'), findsNothing);
    expect(tester.getRect(fab).bottom, lessThan(tester.getRect(location).top));
    expect(tester.getRect(button).top,
        greaterThan(tester.getRect(location).bottom));
    expect(tester.element(fab), same(connection));
    await tester.tap(button);
    expect(controller.updateDownloads, 1);
    controller.appUpdateState.value = const AppUpdateState(
        release: release, phase: AppUpdatePhase.downloading, progress: 0.58);
    await tester.pumpAndSettle();
    expect(tester.getSize(button), const Size(184, 56));
    expect(tester.widget<DownloadProgress>(find.byType(DownloadProgress)).value,
        0.58);
    expect(find.textContaining(RegExp(r'^58\s*%$')), findsOneWidget);
    controller.appUpdateState.value = AppUpdateState.available(release);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Свернуть меню'));
    await tester.pumpAndSettle();
    expect(tester.getSize(button), const Size(56, 56));
    expect(find.byTooltip('Новая версия v0.6.0'), findsOneWidget);
    controller.appUpdateState.value = const AppUpdateState(
      release: release,
      phase: AppUpdatePhase.downloading,
    );
    await tester.pump();
    final ring = find.descendant(
        of: update, matching: find.byType(CircularProgressIndicator));
    expect(tester.widget<CircularProgressIndicator>(ring).value, isNull);
    final progress = find.descendant(
        of: update, matching: find.byType(LinearProgressIndicator));
    expect(progress, findsNothing);
    expect(find.byTooltip('Загрузка обновления…'), findsOneWidget);
    expect(
        find.descendant(
            of: button, matching: find.byIcon(Icons.download_rounded)),
        findsOneWidget);
    controller.appUpdateState.value = const AppUpdateState(
      release: release,
      phase: AppUpdatePhase.downloading,
      progress: 0.58,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<CircularProgressIndicator>(ring).value, 0.58);
    expect(progress, findsNothing);
    expect(
        find.descendant(
          of: button,
          matching: find.textContaining(RegExp(r'^58\s*%$')),
        ),
        findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    final details = find.byType(Dialog);
    expect(find.descendant(of: details, matching: find.text('Отмена')),
        findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    controller.appUpdateState.value = const AppUpdateState(
      release: release,
      phase: AppUpdatePhase.readyToInstall,
    );
    await tester.pumpAndSettle();
    expect(find.text('Установить'), findsNothing);
    expect(find.byTooltip('Установить'), findsOneWidget);
    await tester.tap(button);
    expect(controller.updateInstalls, 1);

    await _resize(tester, container, const Size(390, 850));
    expect(update, findsNothing);
    final mobile = find.byType(HomeActionArea);
    expect(find.descendant(of: mobile, matching: find.text('Установить')),
        findsOneWidget);

    await _resize(tester, container, const Size(1080, 850));
    controller.appUpdateState.value = null;
    await tester.pumpAndSettle();
    expect(update, findsNothing);
    expect(
        tester.getRect(fab).top, greaterThan(tester.getRect(location).bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('599 / 600 / 839 / 840 dp select the correct rail and content',
      (tester) async {
    final container = await _pumpHome(tester, const Size(599, 960));
    final rail = find.byType(CommonNavigationBar);
    final railAction = find.byType(RailConnectionAction);
    final mobileAction = find.byType(HomeActionArea);
    final fab = find.byType(FloatingActionButton);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(mobileAction, findsOneWidget);
    expect(railAction, findsNothing);
    expect(fab, findsNothing);
    expect(find.text('Включить'), findsOneWidget);
    final mobileLabelStyle = tester.widget<Text>(find.text('Включить')).style!;
    await tester.drag(find.byKey(const PageStorageKey('dashboard-scroll')),
        const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(
        tester.widget<Container>(_linksCard()).decoration,
        isA<BoxDecoration>().having((d) => d.borderRadius, 'radius',
            const BorderRadius.vertical(top: Radius.circular(28))));

    await _resize(tester, container, const Size(600, 960));
    expect(find.byType(NavigationBar), findsNothing);
    expect(mobileAction, findsNothing);
    expect(fab, findsOneWidget);
    expect(tester.getSize(fab), const Size(56, 56));
    expect(tester.getSize(rail).width, 88);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.getRect(fab).bottom, closeTo(944, 0.1));
    expect(find.byTooltip('Включить'), findsOneWidget);
    expect(tester.getRect(find.byType(NewsCard)).top,
        greaterThan(tester.getRect(find.text('Подписка')).bottom));
    expect(tester.getRect(_linksCard()).top,
        greaterThan(tester.getRect(find.byType(NewsCard)).bottom));

    await _resize(tester, container, const Size(730, 960));
    final identity = find
        .ancestor(of: find.text('Gektus VPN'), matching: find.byType(Row))
        .first;
    expect(tester.getSize(identity), const Size(360, 88));
    expect(tester.getCenter(identity).dx,
        closeTo(tester.getCenter(_subscriptionCard()).dx, 0.01));

    await tester.tap(find.byTooltip('Развернуть меню'));
    await tester.pumpAndSettle();
    expect(tester.getSize(fab), const Size(184, 56));
    expect(tester.getSize(rail).width, 216);
    expect(find.byTooltip('Включить'), findsNothing);
    final railLabel = find.descendant(of: fab, matching: find.text('Включить'));
    final railLabelStyle = tester.widget<Text>(railLabel).style!;
    expect(railLabelStyle.fontWeight, mobileLabelStyle.fontWeight);
    expect(railLabelStyle.fontSize, mobileLabelStyle.fontSize);

    await _resize(tester, container, const Size(839, 960));
    expect(tester.getSize(rail).width, 216);
    expect(tester.getSize(find.byType(NewsCard)).width, lessThanOrEqualTo(620));

    // A collapsed manual choice in Medium must reset at the Expanded boundary.
    await tester.tap(find.byTooltip('Свернуть меню'));
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width, 88);
    expect(tester.getSize(find.byType(NewsCard)).width, 620);
    await _resize(tester, container, const Size(840, 960));
    expect(tester.getSize(rail).width, 216);
    expect(
        tester.getRect(find.byType(NewsCard)).left,
        greaterThan(
            tester.getRect(find.byType(LinearProgressIndicator)).right));
    expect(mobileAction, findsNothing);
    expect(fab, findsOneWidget);

    await _resize(tester, container, const Size(380, 960));
    expect(mobileAction, findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'resizing from 840 to 380');
    await _resize(tester, container, const Size(840, 960));
    expect(tester.takeException(), isNull, reason: 'resizing from 380 to 840');
    await tester.tap(find.byTooltip('Свернуть меню'));
    await tester.pumpAndSettle();
    await _resize(tester, container, const Size(1100, 960));
    expect(tester.getSize(rail).width, 88);
    await _resize(tester, container, const Size(599, 960));
    expect(mobileAction, findsOneWidget);
    expect(fab, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'menu, destinations and VPN icons keep their axis during animation',
      (tester) async {
    await _pumpHome(tester, const Size(760, 800));
    final rail = find.byType(CommonNavigationBar);
    final fab = find.byType(FloatingActionButton);
    final homeIcon = find.byIcon(Icons.home_rounded);
    Finder indicatorFor(Finder icon) => find
        .ancestor(
          of: icon,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Ink &&
                widget.decoration is ShapeDecoration &&
                (widget.decoration! as ShapeDecoration).shape is StadiumBorder,
          ),
        )
        .first;
    final pill = indicatorFor(homeIcon);

    void expectInkInsideIndicator() {
      Rect? previousTarget;
      for (final icon in [
        Icons.home_rounded,
        Icons.explore_outlined,
        Icons.settings_outlined,
      ]) {
        final indicator = indicatorFor(find.byIcon(icon));
        final target =
            find.ancestor(of: indicator, matching: find.byType(InkWell)).first;
        final targetBounds = tester.getRect(target);
        final border = tester.widget<InkWell>(target).customBorder!;
        final inkBounds = border.getOuterPath(targetBounds).getBounds();
        final indicatorBounds = tester.getRect(indicator);
        expect(targetBounds.width, tester.getSize(rail).width);
        expect(inkBounds.left, closeTo(indicatorBounds.left, 0.01));
        expect(inkBounds.top, closeTo(indicatorBounds.top, 0.01));
        expect(inkBounds.width, closeTo(indicatorBounds.width, 0.01));
        expect(inkBounds.height, closeTo(indicatorBounds.height, 0.01));
        if (previousTarget != null) {
          expect(targetBounds.top - previousTarget.bottom, 8);
        }
        previousTarget = targetBounds;
      }
    }

    void expectAlignedIcons(IconData menuIcon) {
      final left = tester.getRect(rail).left;
      for (final icon in [
        menuIcon,
        Icons.home_rounded,
        Icons.explore_outlined,
        Icons.settings_outlined,
        Icons.play_arrow_rounded,
      ]) {
        final bounds = tester.getRect(find.byIcon(icon));
        expect(bounds.left - left, closeTo(32, 0.01), reason: '$icon');
        expect(bounds.center.dx - left, closeTo(44, 0.01), reason: '$icon');
      }
    }

    expectAlignedIcons(Icons.menu_rounded);
    expectInkInsideIndicator();
    expect(tester.getRect(find.byTooltip('Развернуть меню')).left, 20);
    expect(tester.getSize(pill), const Size(56, 32));
    final colors = Theme.of(tester.element(pill)).colorScheme;
    expect((tester.widget<Ink>(pill).decoration! as ShapeDecoration).color,
        colors.secondaryContainer);
    final title = find.descendant(of: rail, matching: find.text('Главная'));
    expect(tester.getRect(title).top - tester.getRect(pill).bottom, 4);
    expect(tester.widget<Text>(title).style!.fontSize,
        Theme.of(tester.element(title)).textTheme.labelMedium!.fontSize);
    void expectNoDuplicateTooltips() {
      for (final label in ['Главная', 'Локации', 'Настройки']) {
        expect(find.byTooltip(label), findsNothing);
      }
    }

    expectNoDuplicateTooltips();

    await tester.tap(find.byTooltip('Развернуть меню'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getSize(rail).width, inExclusiveRange(88, 216));
    expectAlignedIcons(Icons.menu_open_rounded);
    expectInkInsideIndicator();
    expect(tester.getSize(pill).width, tester.getSize(rail).width - 32);
    expect(tester.getSize(fab).width, tester.getSize(pill).width);
    await tester.pumpAndSettle();
    expectAlignedIcons(Icons.menu_open_rounded);
    expectInkInsideIndicator();
    expect(tester.getRect(find.byTooltip('Свернуть меню')).left, 20);
    expect(tester.getSize(pill), const Size(184, 56));
    expect(title, findsOneWidget);
    expectNoDuplicateTooltips();
    expect(tester.getRect(title).left - tester.getRect(homeIcon).right, 12);
    expect(tester.widget<Text>(title).overflow, TextOverflow.ellipsis);
    expect(tester.widget<FloatingActionButton>(fab).elevation, 0);
    expect(tester.widget<FloatingActionButton>(fab).hoverElevation, 0);

    final locationsIcon = find.byIcon(Icons.explore_outlined);
    final locationsPill = indicatorFor(find.byIcon(Icons.explore_rounded));
    double selectionWidth() {
      final ink = tester.widget<Ink>(locationsPill);
      final decoration = ink.decoration! as ShapeDecoration;
      return decoration.shape
          .getOuterPath(Offset.zero & tester.getSize(locationsPill))
          .getBounds()
          .width;
    }

    await tester.tap(locationsIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(selectionWidth(), inExclusiveRange(0, 184));
    await tester.pumpAndSettle();
    expect(selectionWidth(), 184);
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'dashboard surfaces, anchored profile menu and scroll ($brightness)',
        (tester) async {
      final container = await _pumpHome(
        tester,
        const Size(1600, 900),
        brightness: brightness,
        textScaler: const TextScaler.linear(1.3),
      );
      final rail = find.byType(CommonNavigationBar);
      final links = _linksCard();
      final trigger = find.byType(ProfileSwitcherButton);
      final news = find.byType(NewsCard);
      final colors = Theme.of(tester.element(links)).colorScheme;
      final linksDecoration =
          tester.widget<Container>(links).decoration! as BoxDecoration;
      expect(linksDecoration.borderRadius, BorderRadius.circular(28));
      expect(linksDecoration.color, colors.surfaceContainer);
      final newsCard = tester.widget<Card>(
          find.descendant(of: news, matching: find.byType(Card)).first);
      expect(newsCard.color, linksDecoration.color);
      final subscriptionSurface = tester
          .widget<Container>(_subscriptionCard())
          .decoration! as BoxDecoration;
      expect(subscriptionSurface.color, colors.surfaceContainerHigh);
      final linkRow = find
          .ancestor(
            of: find.text('Канал'),
            matching: find.byType(Material),
          )
          .first;
      expect(
          tester.widget<Material>(linkRow).color,
          brightness == Brightness.dark
              ? colors.surfaceContainerHigh
              : colors.surfaceContainerLowest);
      final subscription = tester.getRect(_subscriptionCard());
      final linksBounds = tester.getRect(links);
      final newsBounds = tester.getRect(news);
      expect(linksBounds.left, subscription.left);
      expect(linksBounds.right, subscription.right);
      expect(linksBounds.top - subscription.bottom, closeTo(18, 0.01));
      expect(newsBounds.left - subscription.right, closeTo(24, 0.01));
      expect(newsBounds.right - subscription.left, closeTo(1160, 0.01));
      expect(subscription.width / newsBounds.width, closeTo(11 / 10, 0.01));
      final cover = find.byType(NewsCover);
      expect(tester.widget<NewsCover>(cover).fit, BoxFit.contain);
      expect(tester.getSize(cover).aspectRatio, 2);
      expect(tester.getSize(cover).height, greaterThan(192));
      final scrollView =
          find.byKey(const PageStorageKey('wide-dashboard-scroll'));
      final identity = find
          .ancestor(of: find.text('Gektus VPN'), matching: find.byType(Row))
          .first;
      final identityBounds = tester.getRect(identity);
      expect(identityBounds.size, const Size(460, 112));
      expect(identityBounds.center.dx, tester.getRect(scrollView).center.dx);
      expect(subscription.top - identityBounds.bottom, closeTo(24, 0.01));
      expect(newsBounds.top, subscription.top);
      final scrollable =
          find.descendant(of: scrollView, matching: find.byType(Scrollable));
      expect(tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
          0);

      for (final extended in [true, false]) {
        expect(tester.getSize(rail).width, extended ? 216 : 88);
        expect(tester.getRect(identity).center.dx,
            tester.getRect(scrollView).center.dx);
        expect(tester.getRect(trigger).left - tester.getRect(rail).right, 24);
        final support = find.ancestor(
          of: find.text('Поддержка'),
          matching: find.byType(FilledButton),
        );
        expect(tester.getRect(support).right, closeTo(1600 - 24, 0.1));
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        final menu = find
            .ancestor(
              of: find.text('Профили'),
              matching: find.byType(Material),
            )
            .first;
        expect(tester.getRect(menu).left,
            closeTo(tester.getRect(trigger).left, 1));
        expect(tester.getRect(menu).top,
            greaterThanOrEqualTo(tester.getRect(trigger).bottom));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Профили'), findsNothing);
        if (extended) {
          await tester.tap(find.byTooltip('Свернуть меню'));
          await tester.pumpAndSettle();
        }
      }

      await _resize(tester, container, const Size(1600, 390));
      expect(tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
          greaterThan(0));
      await tester.drag(scrollView, const Offset(0, -500));
      await tester.pumpAndSettle();
      final contentBottom =
          math.max(tester.getRect(links).bottom, tester.getRect(news).bottom);
      expect(tester.getRect(scrollView).bottom - contentBottom, closeTo(24, 1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the rail connection action stays available while navigating',
      (tester) async {
    final container = await _pumpHome(tester, const Size(1080, 800));
    final fab = find.byType(FloatingActionButton);

    await tester.tap(find.byTooltip('Свернуть меню'));
    await tester.pumpAndSettle();
    expect(tester.getSize(fab), const Size(56, 56));
    expect(
        tester.widget<FloatingActionButton>(fab).shape, const StadiumBorder());
    final collapsedButton = tester.getRect(fab);
    expect(find.text('00:00:00'), findsNothing);
    await tester.tap(fab);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Выключить'), findsOneWidget);
    expect(find.descendant(of: fab, matching: find.byIcon(Icons.pause_rounded)),
        findsOneWidget);
    expect(tester.widget<FloatingActionButton>(fab).backgroundColor,
        Theme.of(tester.element(fab)).colorScheme.primaryContainer);
    expect(tester.getRect(fab), collapsedButton);
    expect(find.text('00:00:00'), findsOneWidget);
    container.read(runTimeProvider.notifier).value =
        const Duration(hours: 25, minutes: 1, seconds: 2).inMilliseconds;
    await tester.pumpAndSettle();
    final compactTimer = find.text('1 д.\n01:01:02');
    expect(tester.getRect(compactTimer).bottom, lessThan(collapsedButton.top));
    expect(tester.getRect(compactTimer).center.dx,
        closeTo(collapsedButton.center.dx, 0.01));

    await tester.tap(find.byTooltip('Развернуть меню'));
    await tester.pumpAndSettle();
    expect(tester.getSize(fab), const Size(184, 56));
    expect(find.byTooltip('Выключить'), findsNothing);
    final timer = find.text('1 д. 01:01:02');
    expect(tester.getRect(timer).center.dx,
        closeTo(tester.getRect(fab).center.dx, 0.01));
    final disconnect =
        find.descendant(of: fab, matching: find.text('Выключить'));
    for (final (outlined, filled) in [
      (Icons.explore_outlined, Icons.explore_rounded),
      (Icons.settings_outlined, Icons.settings_rounded),
    ]) {
      final rail = find.byType(CommonNavigationBar);
      await tester
          .tap(find.descendant(of: rail, matching: find.byIcon(outlined)));
      await tester.pumpAndSettle();
      expect(find.descendant(of: rail, matching: find.byIcon(filled)),
          findsOneWidget);
      expect(find.descendant(of: rail, matching: find.byIcon(outlined)),
          findsNothing);
      expect(fab, findsOneWidget);
      expect(find.byType(HomeActionArea), findsNothing);
      expect(disconnect, findsOneWidget);
      expect(timer, findsOneWidget);
    }
    expect(find.text('Settings content'), findsOneWidget);

    await tester.tap(fab);
    await tester.pumpAndSettle();
    expect(find.descendant(of: fab, matching: find.text('Включить')),
        findsOneWidget);
    expect(tester.widget<FloatingActionButton>(fab).backgroundColor,
        Theme.of(tester.element(fab)).colorScheme.primary);
    expect(timer, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short windows scroll the rail including the VPN action',
      (tester) async {
    final container = await _pumpHome(tester, const Size(1000, 416));
    final rail = find.byType(CommonNavigationBar);
    final fab = find.byType(FloatingActionButton);
    final railScroll =
        find.ancestor(of: fab, matching: find.byType(Scrollable));
    expect(railScroll, findsNothing);

    await _resize(tester, container, const Size(1000, 400));
    expect(tester.getSize(rail).height, lessThan(360));
    expect(railScroll, findsOneWidget);

    await _resize(tester, container, const Size(1000, 260));
    expect(fab.hitTestable(), findsNothing);
    await tester.drag(rail, const Offset(0, -175));
    await tester.pumpAndSettle();
    expect(fab.hitTestable(), findsOneWidget);
    await tester.tap(fab);
    await tester.pumpAndSettle();
    expect(find.descendant(of: fab, matching: find.byIcon(Icons.pause_rounded)),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard activation keeps focus on the selected destination',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await _pumpHome(tester, const Size(1000, 800));
      final rail = find.byType(CommonNavigationBar);
      final locationIcon = find.descendant(
        of: rail,
        matching: find.byIcon(Icons.explore_outlined),
      );
      final locationFocus = Focus.of(tester.element(locationIcon));
      for (var i = 0; i < 8 && !locationFocus.hasPrimaryFocus; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(locationFocus.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Locations content'), findsOneWidget);
      expect(locationFocus.hasPrimaryFocus, isTrue);
      final destination = find.descendant(
        of: rail,
        matching: find.bySemanticsLabel('Локации'),
      );
      expect(tester.getSemantics(destination).flagsCollection.isSelected,
          Tristate.isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('narrow desktop windows keep action cursors after resizing',
      (tester) async {
    final container = await _pumpHome(tester, const Size(1200, 840),
        withNotifications: true, withNews: false, withPlan: true);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    for (final width in [1200.0, 480.0]) {
      await _resize(tester, container, Size(width, 920));
      for (final target in [
        find.byType(NotificationBell),
        find.byIcon(Icons.support_agent_rounded),
        find.byType(ProfileSwitcherButton),
        find.text('Обновить'),
        find.text('Продлить'),
        find.text('Канал'),
        find.text('Включить'),
        find.descendant(
          of: find.byType(CommonNavigationBar),
          matching: find.text('Локации'),
        ),
      ]) {
        await mouse.moveTo(tester.getCenter(target));
        await tester.pumpAndSettle();
        expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
            SystemMouseCursors.click,
            reason: '$target at $width');
      }
      // The fixture has no URL, so copying the subscription is unavailable.
      await mouse.moveTo(tester.getCenter(find.byIcon(Icons.share_rounded)));
      await tester.pumpAndSettle();
      expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.basic);
    }
    await mouse.moveTo(tester.getCenter(find.text('Локации')));
    await mouse.down(tester.getCenter(find.text('Локации')));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.text('Locations content'), findsOneWidget);
  });

  testWidgets('desktop actions use a click cursor over their interactive area',
      (tester) async {
    final container = await _pumpHome(tester, const Size(1280, 900));
    container.read(profilesProvider.notifier).setProfile(
          const Profile(
              id: 'popover-profile',
              label: 'Профиль для проверки',
              autoUpdateDuration: Duration(hours: 1)),
        );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    for (final action in [
      find.byType(ProfileSwitcherButton),
      find.byTooltip('Свернуть меню'),
      find.byType(FloatingActionButton),
      find.text('Обновить'),
      find.byType(NewsCover),
      find.text('Все новости'),
      find.text('Канал'),
      find.descendant(
        of: find.byType(CommonNavigationBar),
        matching: find.text('Локации'),
      ),
    ]) {
      expect(action, findsOneWidget);
      await mouse.moveTo(tester.getCenter(action));
      await tester.pumpAndSettle();
      expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.click,
          reason: '$action');
    }
    await tester.tap(find.byType(ProfileSwitcherButton));
    await tester.pumpAndSettle();
    for (final action in [
      find.text('Профиль для проверки'),
      find.byTooltip('Управление'),
      find.text('Добавить профиль'),
    ]) {
      expect(action, findsOneWidget);
      await mouse.moveTo(tester.getCenter(action));
      await tester.pumpAndSettle();
      expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.click,
          reason: '$action');
    }
  });
}
