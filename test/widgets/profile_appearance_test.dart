import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/clash/interface.dart';
import 'package:gektusclashx/common/provider_palette.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/manager/theme_manager.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/access.dart';
import 'package:gektusclashx/views/application_setting.dart';
import 'package:gektusclashx/views/profiles/profile_row.dart';
import 'package:gektusclashx/views/profiles/profiles.dart';
import 'package:gektusclashx/views/proxies/providers.dart';
import 'package:gektusclashx/views/proxies/setting.dart';
import 'package:gektusclashx/views/theme.dart';
import 'package:gektusclashx/views/tools.dart';
import 'package:gektusclashx/widgets/profile_avatar.dart';
import 'package:gektusclashx/widgets/scaffold.dart';
import 'package:re_editor/re_editor.dart';

import '../support/news_test_app.dart';

class _Core extends Fake implements ClashHandlerInterface {
  @override
  Future<bool> get isInit async => true;
}

const _managed = Profile(
    id: 'provider',
    label: 'First service',
    url: 'https://example.invalid/test',
    subscriptionInfo: SubscriptionInfo(total: 1073741824, download: 1048576),
    autoUpdateDuration: Duration(hours: 1),
    providerHeaders: {
      'gektusclashx-custom': 'update',
      'gektusclashx-settings': 'minimize-on-exit:true',
      'gektusclashx-hex': '#123456:vibrant:pureblack',
    });
const _local = Profile(id: 'local', autoUpdateDuration: Duration(days: 1));

Future<ProviderContainer> _mount(WidgetTester tester, Widget view,
    {double width = 360, Brightness brightness = Brightness.dark}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      isAndroidTVProvider.overrideWith((_) async => false),
      moreToolsSelectorStateProvider.overrideWith(
          (_) => const MoreToolsSelectorState(navigationItems: [])),
    ],
    child: MaterialApp(
      navigatorKey: globalState.navigatorKey,
      locale: const Locale('ru'),
      supportedLocales: AppLocalizations.delegate.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: ThemeData(brightness: brightness, useMaterial3: true),
      home: Scaffold(body: view),
    ),
  ));
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byWidget(view)));
}

void main() {
  setUp(() {
    initializeNewsTestState();
    clashCore.clashInterface = _Core();
    globalState.accentColor = Colors.green;
    globalState.config = const Config(
        themeProps: ThemeProps(primaryColor: 0xffabcdef),
        profiles: [_managed, _local],
        currentProfileId: 'provider');
  });

  testWidgets('desktop settings use the pane and scroll from the outer margin',
      (tester) async {
    await _mount(tester, const ToolsView(), width: 1220);
    tester.view.physicalSize = const Size(1220, 500);
    await tester.pumpAndSettle();
    final row = find.ancestor(
        of: find.byIcon(Icons.language_rounded),
        matching: find.byType(ListTile));
    expect(tester.getSize(row.first).width, greaterThan(1100));
    expect(find.byType(Scrollbar), findsOneWidget);
    final position =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    expect(position.pixels, 0);
    await tester.sendEventToBinding(const PointerScrollEvent(
        position: Offset(1206, 220), scrollDelta: Offset(0, 100)));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets(
      'motion selector preserves the existing preference and respects system settings',
      (tester) async {
    globalState.config = globalState.config.copyWith(
        appSetting: AppSettingProps.fromJson({'isAnimateToPage': false}));
    final container = await _mount(tester, Consumer(builder: (context, ref, _) {
      globalState.appController = AppController(context, ref);
      return const ThemeManager(child: MotionModeItem());
    }));
    final item = find.byType(MotionModeItem);
    bool reduced() => MediaQuery.of(tester.element(item)).disableAnimations;
    expect(reduced(), isTrue);
    await tester.tap(find.text(AppLocalizations.current.motionTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLocalizations.current.motionFull));
    await tester.pumpAndSettle();
    expect(container.read(appSettingProvider).motionMode, AppMotionMode.full);
    expect(reduced(), isFalse);
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearAccessibilityFeaturesTestValue);
    platform.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    expect(reduced(), isTrue);
  });

  testWidgets('quick picker keeps distinct suffixes at double text size',
      (tester) async {
    const names = ['Service 01', 'Service 02'];
    await _mount(
        tester,
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Column(children: [
            for (final name in names)
              ProfileRow(
                  profile: _managed,
                  name: name,
                  selected: name == names.first,
                  onTap: () {},
                  groupRadius: null),
          ]),
        ));
    for (final name in names) {
      final text = tester.renderObject<RenderParagraph>(find.text(name));
      expect(text.didExceedMaxLines, isFalse);
      expect(text.size.height, greaterThan(40));
    }
  });

  testWidgets(
      'dialog dismissal keeps the locale and only an explicit system choice clears it',
      (tester) async {
    globalState.config = globalState.config
        .copyWith(appSetting: const AppSettingProps(locale: 'ru'));
    final container = await _mount(tester, const ToolsView());
    String? locale() => container.read(appSettingProvider).locale;
    Future<void> open() async {
      await tester.tap(find.byIcon(Icons.language_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    }

    await open();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(locale(), 'ru');
    await open();
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(locale(), 'ru');
    await open();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(locale(), 'ru');
    await open();
    final selected = find.widgetWithText(RadioListTile<int>, 'Русский');
    await tester
        .tap(find.descendant(of: selected, matching: find.byType(Radio<int>)));
    await tester.pumpAndSettle();
    expect(locale(), 'ru');
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(locale(), 'en');
    await open();
    await tester.tap(find.text('Как в системе'));
    await tester.pumpAndSettle();
    expect(locale(), isNull);
  });

  test('palette accepts standalone options and ignores invalid colors', () {
    const personal = ThemeProps();
    expect(providerPalette(personal, 'not-a-color'), isNull);
    expect(providerPalette(personal, 'pureBlack')?.pureBlack, isTrue);
    expect(providerPalette(personal, 'expressive')?.schemeVariant,
        DynamicSchemeVariant.expressive);
    expect(providerPalette(personal, 'ff345678')?.primaryColor, 0xff345678);
  });

  test('system accent is distinct from a missing seed after a restart', () {
    const config = Config(themeProps: ThemeProps(primaryColor: null));
    final restored = Config.compatibleFromJson(jsonDecode(jsonEncode(config)));
    expect(restored.themeProps.primaryColor, isNull);
    expect(
        ThemeProps.fromJson({}).primaryColor, const ThemeProps().primaryColor);
  });

  testWidgets('profile warnings identify unusable subscriptions',
      (tester) async {
    globalState.config = Config(
        themeProps: const ThemeProps(),
        profiles: [
          _managed.copyWith(
              subscriptionInfo: const SubscriptionInfo(expire: 1),
              lastUpdateDate:
                  DateTime.now().subtract(const Duration(minutes: 51))),
          _local.copyWith(
              subscriptionInfo:
                  const SubscriptionInfo(total: 12, upload: 2, download: 10)),
        ],
        currentProfileId: _managed.id);
    await _mount(
        tester,
        const CommonScaffold(
            title: 'Profiles', disableBackground: true, body: ProfilesView()),
        width: 320);
    expect(find.text(AppLocalizations.current.subscriptionExpired),
        findsOneWidget);
    expect(
        find.text(AppLocalizations.current.trafficExhausted), findsOneWidget);
    expect(find.text('51 минуту назад'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('app access keeps selection when the current mode is pressed',
      (tester) async {
    globalState.appState = globalState.appState.copyWith(packages: const [
      Package(
          packageName: 'app.one',
          label: 'Demo',
          system: false,
          internet: true,
          lastUpdateTime: 0),
    ]);
    final container = await _mount(tester, Consumer(builder: (context, ref, _) {
      globalState.appController = AppController(context, ref);
      return TextButton(
          onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute(
              builder: (_) => const Scaffold(body: AccessView()))),
          child: const Text('Open'));
    }), width: 320);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final strings = AppLocalizations.current;
    await tester.tap(find.text(strings.appAccessControl));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.excludeFromVpn));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final control = container.read(vpnSettingProvider).accessControl;
    expect(control.enable, isTrue);
    expect(control.rejectList, ['app.one']);
  });

  testWidgets('app switches unlock when managed fields disappear',
      (tester) async {
    final container = await _mount(tester, const ApplicationSettingView());
    final strings = AppLocalizations.current;
    final minimize = find.widgetWithText(ListTile, strings.minimizeOnExit);
    expect(tester.widget<ListTile>(minimize).onTap, isNull);
    expect(
        tester
            .widget<ListTile>(find.widgetWithText(ListTile, strings.autoRun))
            .onTap,
        isNotNull);
    container.read(profilesProvider.notifier).updateProfile(
        _managed.id, (profile) => profile.copyWith(providerHeaders: const {}));
    await tester.pumpAndSettle();
    expect(find.byType(OverrideProviderSettingsItem), findsNothing);
    expect(tester.widget<ListTile>(minimize).onTap, isNotNull);
  });

  for (final reduced in [false, true]) {
    testWidgets('open and close app settings, reduced motion $reduced',
        (tester) async {
      final platform = tester.binding.platformDispatcher;
      addTearDown(platform.clearAccessibilityFeaturesTestValue);
      platform.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reduced);
      globalState.appState =
          globalState.appState.copyWith(viewSize: const Size(360, 900));
      final container = await _mount(tester, const ToolsView());
      final strings = AppLocalizations.current;
      await tester.tap(find.text(strings.application));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final view = find.byType(ApplicationSettingView);
      final route = ModalRoute.of(tester.element(view))!;
      expect(route.animation!.isCompleted, reduced);
      await tester.pumpAndSettle();
      final minimize = find.widgetWithText(ListTile, strings.minimizeOnExit);
      expect(tester.widget<ListTile>(minimize).onTap, isNull);
      await tester.tap(find.text(strings.overrideProviderSettings));
      await tester.pumpAndSettle();
      expect(
          container.read(appSettingProvider).overrideProviderSettings, isTrue);
      expect(tester.widget<ListTile>(minimize).onTap, isNotNull);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(view, findsNothing);
      expect(find.text(strings.application), findsOneWidget);
    });
  }

  testWidgets('desktop palette centers full and partial rows in a sheet',
      (tester) async {
    await _mount(
        tester, const Center(child: SizedBox(width: 400, child: ThemeView())),
        width: 1000);
    await tester.tap(find.text(AppLocalizations.current.personalPalette));
    await tester.pumpAndSettle();
    final palette = find
        .ancestor(
            of: find.byIcon(Icons.colorize_rounded),
            matching: find.byType(Wrap))
        .first;
    final rows = <double, List<double>>{};
    for (final child in tester.widget<Wrap>(palette).children) {
      final center = tester.getCenter(find.byWidget(child));
      (rows[center.dy] ??= []).add(center.dx);
    }
    expect(rows.length, greaterThan(1));
    for (final row in rows.values) {
      expect((row.first + row.last) / 2, closeTo(500, .01));
    }
  });

  testWidgets('system swatch stays recognizable and cannot be removed',
      (tester) async {
    final container = await _mount(tester, const ThemeView());
    await tester.tap(find.text(AppLocalizations.current.personalPalette));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.colorize_rounded));
    await tester.pumpAndSettle();
    expect(container.read(effectiveThemeProvider).primaryColor, isNull);
    expect(find.byIcon(Icons.colorize_rounded), findsOneWidget);
    expect(
        tester
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.delete_outline_rounded))
            .onPressed,
        isNull);
  });

  testWidgets('scheme picker previews every variant at narrow widths',
      (tester) async {
    globalState.appState =
        globalState.appState.copyWith(viewSize: const Size(320, 900));
    final container = await _mount(tester, const ThemeView(), width: 320);
    final strings = AppLocalizations.current;
    await tester.tap(find.text(strings.personalPalette));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(strings.colorSchemes));
    await tester.tap(find.text(strings.colorSchemes));
    await tester.pumpAndSettle();
    final options = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(ListTile));
    expect(options, findsNWidgets(DynamicSchemeVariant.values.length));
    expect(
        tester.widgetList<ListTile>(options).every((o) => o.trailing != null),
        isTrue);
    await tester.ensureVisible(options.last);
    await tester.pumpAndSettle();
    await tester.tap(options.last);
    await tester.pumpAndSettle();
    expect(container.read(effectiveThemeProvider).schemeVariant,
        DynamicSchemeVariant.values.last);
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'personal palette survives refresh and profile changes ($brightness)',
        (tester) async {
      final container =
          await _mount(tester, const ThemeView(), brightness: brightness);
      final strings = AppLocalizations.current;
      ThemeProps effective() => container.read(effectiveThemeProvider);
      expect(effective().primaryColor, 0xff123456);
      expect(effective().pureBlack, isTrue);
      expect(effective().schemeVariant, DynamicSchemeVariant.vibrant);
      expect(find.text(strings.colorSchemes), findsNothing);
      await tester.tap(find.text(strings.light));
      await tester.pumpAndSettle();
      expect(effective().themeMode, ThemeMode.light);
      await tester.tap(find.text(strings.personalPalette));
      await tester.pumpAndSettle();
      expect(effective().primaryColor, 0xffabcdef);
      expect(find.text(strings.colorSchemes), findsOneWidget);
      await tester.tap(find.text(strings.pureBlackMode));
      await tester.pumpAndSettle();
      expect(effective().pureBlack, isTrue);
      container.read(profilesProvider.notifier).updateProfile(
          'provider',
          (p) => p.copyWith(providerHeaders: {
                ...p.providerHeaders,
                'gektusclashx-hex': 'aa3344:neutral'
              }));
      await tester.pumpAndSettle();
      final restored = Profile.fromJson(
          jsonDecode(jsonEncode(container.read(currentProfileProvider))));
      expect(restored.usePersonalPalette, isTrue);
      expect(effective().primaryColor, 0xffabcdef);
      await tester.tap(find.text(strings.personalPalette));
      await tester.pumpAndSettle();
      expect(effective().primaryColor, 0xffaa3344);
      expect(effective().pureBlack, isFalse);
      expect(effective().themeMode, ThemeMode.light);
      container.read(currentProfileIdProvider.notifier).value = 'local';
      await tester.pumpAndSettle();
      expect(find.text(strings.personalPalette), findsNothing);
      expect(effective().primaryColor, 0xffabcdef);
      expect(effective().pureBlack, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final view in [const ThemeView(), const ProxiesSetting()]) {
    testWidgets('large text in a narrow ${view.runtimeType} wraps the choices',
        (tester) async {
      await _mount(
          tester,
          MediaQuery(
            data: const MediaQueryData(
                size: Size(320, 900), textScaler: TextScaler.linear(1.6)),
            child: view,
          ),
          width: 320);
      expect(find.byType(ChoiceChip), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('configuration requires opt-in and a matching applied profile',
      (tester) async {
    final container = await _mount(tester, const ToolsView(), width: 1100);
    final item = find.text(AppLocalizations.current.runtimeConfig);
    expect(item, findsNothing);
    void setHeader(String? value) =>
        container.read(profilesProvider.notifier).updateProfile(
            'provider',
            (p) => p.copyWith(providerHeaders: {
                  if (value != null) 'gektusclashx-showconfig': value
                }));
    setHeader('false');
    await tester.pumpAndSettle();
    expect(item, findsNothing);
    setHeader('true');
    await tester.pumpAndSettle();
    expect(item, findsOneWidget);
    container.read(runtimeConfigProvider.notifier).state =
        (id: 'local', config: {'name': 'old'});
    expect(container.read(visibleRuntimeConfigProvider), isNull);
    container.read(runtimeConfigProvider.notifier).state =
        (id: 'provider', config: {'name': 'new'});
    await tester.ensureVisible(item);
    await tester.tap(item);
    await tester.pumpAndSettle();
    final viewer = find.byType(CodeEditor);
    expect(tester.widget<CodeEditor>(viewer).readOnly, isTrue);
    expect(tester.getSize(viewer).width, greaterThan(900));
    setHeader(null);
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
    expect(container.read(visibleRuntimeConfigProvider), isNull);
  });

  testWidgets(
      'profiles adapt to available space without repeating plan details',
      (tester) async {
    await _mount(
        tester,
        const CommonScaffold(
            title: 'Profiles', disableBackground: true, body: ProfilesView()),
        width: 1200);
    expect(find.byType(ProfileAvatar), findsNWidgets(2));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.textContaining('МБ'), findsNothing);
    expect(find.text(AppLocalizations.current.subscriptionUnlimited),
        findsNothing);
    expect(
        find.byTooltip(
            AppLocalizations.current.profileActions('First service')),
        findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    final cards = find.byType(ProfileItem);
    expect(tester.widget<ProfileItem>(cards.first).groupRadius, isNull);
    expect(tester.getTopLeft(cards.first).dy, tester.getTopLeft(cards.last).dy);
    expect(tester.getCenter(cards.first).dx + tester.getCenter(cards.last).dx,
        1200);
    tester.view.physicalSize = const Size(320, 860);
    await tester.pumpAndSettle();
    final first = tester.widget<ProfileItem>(cards.first).groupRadius!;
    final last = tester.widget<ProfileItem>(cards.last).groupRadius!;
    expect(first.bottomLeft, last.topLeft);
    expect(first.topLeft.x, greaterThan(first.bottomLeft.x));
    expect(
        tester.getTopLeft(cards.last).dy - tester.getBottomLeft(cards.first).dy,
        2);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'providers use a segmented list per kind and correct plural forms',
      (tester) async {
    final source = ExternalProvider(
        name: 'alpha',
        type: 'Proxy',
        count: 21,
        vehicleType: 'HTTP',
        updateAt: DateTime.now().subtract(const Duration(minutes: 51)));
    globalState.appState = globalState.appState.copyWith(providers: [
      source,
      source.copyWith(name: 'beta', type: 'Rule', count: 2),
      source.copyWith(name: 'gamma', type: 'Rule', count: 5)
    ]);
    await _mount(tester, const ProvidersView());
    final rows = find.byType(ProviderItem);
    BorderRadius rowShape(int index) => tester
        .element(rows.at(index))
        .findAncestorWidgetOfExactType<Material>()!
        .borderRadius! as BorderRadius;
    expect(rowShape(0).topLeft, rowShape(0).bottomLeft);
    expect(rowShape(1).bottomLeft, rowShape(2).topLeft);
    expect(rowShape(1).bottomLeft.x, lessThan(rowShape(1).topLeft.x));
    expect(find.text('51 минуту назад'), findsNWidgets(3));
    expect(find.byIcon(Icons.schedule_rounded), findsNWidgets(3));
    expect(find.textContaining('·'), findsNothing);
    expect(find.byTooltip('21 запись'), findsOneWidget);
    expect(find.byTooltip('2 записи'), findsOneWidget);
    expect(find.byTooltip('5 записей'), findsOneWidget);
    expect(find.text('Источники прокси'), findsOneWidget);
    expect(find.text('Источники правил'), findsOneWidget);
    final name = find
        .descendant(
            of: find.byType(ProviderItem).first,
            matching: find.byType(RichText))
        .first;
    expect(tester.getCenter(find.text('21')).dy,
        closeTo(tester.getCenter(name).dy, 1));
    expect(
        tester.getBottomLeft(find.text('21')).dy,
        lessThanOrEqualTo(
            tester.getTopLeft(find.text('51 минуту назад').first).dy));
    expect(tester.getSemantics(find.text('21')).label, contains('21 запись'));
  });
}
