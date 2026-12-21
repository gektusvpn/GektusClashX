import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/dashboard/widgets/support.dart';
import 'package:gektusclashx/views/profiles/add_profile.dart';
import 'package:gektusclashx/views/profiles/profile_switcher.dart';
import 'package:gektusclashx/views/profiles/profiles.dart';
import 'package:gektusclashx/widgets/profile_avatar.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../support/news_test_app.dart';

class _RecordingUrlLauncher extends UrlLauncherPlatform {
  final urls = <String>[];

  @override
  Null get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    urls.add(url);
    return true;
  }
}

Profile _withContacts(Map<String, String> headers) => Profile(
      id: 'support-test',
      label: 'Support test',
      autoUpdateDuration: const Duration(hours: 1),
      providerHeaders: headers,
    );

Future<ProviderContainer> _pumpHeader(WidgetTester tester,
    {Map<String, String> headers = const {},
    bool tv = false,
    double width = 800,
    double textScale = 1,
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    List<Profile> otherProfiles = const [],
    String profileName = 'Support test'}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer(overrides: [
    isAndroidTVProvider.overrideWith((ref) async => tv),
  ]);
  final profile = _withContacts(headers).copyWith(label: profileName);
  globalState.config = globalState.config.copyWith(
    profiles: [profile, ...otherProfiles],
    currentProfileId: profile.id,
  );
  await container.read(isAndroidTVProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.delegate.supportedLocales,
      navigatorKey: globalState.navigatorKey,
      theme: ThemeData(
        brightness: brightness,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: CommonScaffold(
        title: locale.languageCode == 'ru' ? 'Главная' : 'Home',
        titleContent: tv ? null : ProfileSwitcherButton(isMobile: width <= 600),
        titleSpacing: tv ? null : 16,
        actions: const [DashboardHeaderActions()],
        body: const SizedBox(),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });
  return container;
}

void main() {
  late _RecordingUrlLauncher launcher;
  setUp(() {
    final previous = UrlLauncherPlatform.instance;
    launcher = _RecordingUrlLauncher();
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = previous);
  });
  // Resolve the shared platform future outside individual tests' fake async zones.
  setUpAll(() async {
    await system.isAndroidTV;
  });
  setUp(() async {
    initializeNewsTestState();
    await AppLocalizations.load(const Locale('en'));
  });

  testWidgets('header follows subscription changes and ignores empty contacts',
      (tester) async {
    final container = await _pumpHeader(tester,
        headers: {'support-url': '  ', 'support-email': '\t'});
    expect(find.byIcon(Icons.support_agent_rounded), findsNothing);
    expect(find.byTooltip('Settings'), findsNothing);

    container
        .read(profilesProvider.notifier)
        .setProfile(_withContacts({'support-email': 'help@example.com'}));
    await tester.pumpAndSettle();
    expect(find.text('Support'), findsOneWidget);
    container.read(currentProfileIdProvider.notifier).value = null;
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.support_agent_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'mobile menu stays anchored, labels Telegram, and closes on Escape',
      (tester) async {
    await _pumpHeader(tester, width: 360, headers: {
      'support-url': ' https://t.me/support ',
      'support-email': 'help@example.com',
    });
    await tester.tap(find.byIcon(Icons.support_agent_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNWidgets(2));
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.byType(AdaptiveSheetScaffold), findsNothing);
    final menu = tester.getRect(find.byType(MenuItemButton).first);
    expect(menu.left, greaterThanOrEqualTo(8));
    expect(menu.right, lessThanOrEqualTo(352));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final contacts in [
    {'support-url': ' https://example.com/help '},
    {'support-email': ' help@example.com '},
    {'support-email': 'mailto:help@example.com'},
  ]) {
    testWidgets('one contact goes directly to link handling: $contacts',
        (tester) async {
      await _pumpHeader(tester, headers: contacts);
      await tester.runAsync(() async {
        await tester.tap(find.byIcon(Icons.support_agent_rounded));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(find.byType(MenuItemButton), findsNothing);
      expect(find.byType(AdaptiveSheetScaffold), findsNothing);
      if (contacts.containsKey('support-url')) {
        final link = tester.widget<SelectableText>(find.byType(SelectableText));
        expect(link.textSpan!.toPlainText(), 'https://example.com/help');
        expect(launcher.urls, isEmpty);
        globalState.navigatorKey.currentState!.pop(false);
      } else {
        expect(find.byType(SelectableText), findsNothing);
        expect(launcher.urls, ['mailto:help@example.com']);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('desktop menu opens the selected website or email',
      (tester) async {
    await _pumpHeader(tester, headers: {
      'support-url': 'https://example.com/help',
      'support-email': 'help@example.com',
    });
    for (final method in ['Website', 'Email']) {
      await tester.tap(find.byIcon(Icons.support_agent_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(method));
      await tester
          .pump(); // Menu actions run after focus is restored this frame.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.byType(MenuItemButton), findsNothing);
      if (method == 'Website') {
        final link = tester.widget<SelectableText>(find.byType(SelectableText));
        expect(link.textSpan!.toPlainText(), 'https://example.com/help');
        expect(launcher.urls, isEmpty);
        globalState.navigatorKey.currentState!.pop(false);
      } else {
        expect(find.byType(SelectableText), findsNothing);
        expect(launcher.urls, ['mailto:help@example.com']);
      }
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  for (final locale in [const Locale('en'), const Locale('ru')]) {
    for (final width in [320.0, 360.0, 390.0]) {
      testWidgets('mobile header shows support label ($locale, $width)',
          (tester) async {
        await _pumpHeader(tester,
            width: width,
            locale: locale,
            headers: {'support-url': 'https://example.com'});
        final label =
            find.text(locale.languageCode == 'ru' ? 'Поддержка' : 'Support');
        expect(label, findsOneWidget);
        final button = tester.getRect(
            find.ancestor(of: label, matching: find.byType(FilledButton)));
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(width));
        expect(tester.getRect(find.byType(ProfileSwitcherButton)).right,
            lessThanOrEqualTo(button.left));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
      'narrow header with large text keeps the profile pill and support',
      (tester) async {
    await _pumpHeader(tester,
        width: 320,
        textScale: 2,
        headers: {'support-url': 'https://example.com'});
    expect(find.text('Support'), findsNothing);
    expect(find.byTooltip('Support'), findsOneWidget);
    final support = find.ancestor(
        of: find.byIcon(Icons.support_agent_rounded),
        matching: find.byType(IconButton));
    expect(tester.getSize(support), const Size(48, 48));
    final pill = find.byType(ProfileSwitcherButton);
    expect(tester.getRect(pill).right,
        lessThanOrEqualTo(tester.getRect(support).left));
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'profile pill fits beside labeled support at 360dp ($brightness)',
        (tester) async {
      await _pumpHeader(tester,
          brightness: brightness,
          width: 360,
          locale: const Locale('ru'),
          textScale: 1.4,
          headers: {'support-url': 'https://example.com'});
      final support = find.ancestor(
          of: find.text('Поддержка'), matching: find.byType(FilledButton));
      final profile = find.descendant(
          of: find.byType(ProfileSwitcherButton),
          matching: find.byType(FilledButton));
      final supportVisual =
          find.descendant(of: support, matching: find.byType(Material));
      final profileVisual = find.descendant(
          of: profile,
          matching: find.byWidgetPredicate(
              (widget) => widget is Material && widget.shape is StadiumBorder));
      final avatar =
          find.descendant(of: profile, matching: find.byType(ProfileAvatar));
      final chevron = find.descendant(
          of: profile,
          matching: find.byIcon(Icons.keyboard_arrow_down_rounded));
      final profileBox = tester.getRect(profileVisual);
      final avatarBox = tester.getRect(avatar);
      final chevronBox = tester.getRect(chevron);
      final surface = tester.widget<Material>(profileVisual);
      final colors = Theme.of(tester.element(profileVisual)).colorScheme;
      expect(surface.color, colors.surfaceContainerHigh);
      expect((surface.shape! as StadiumBorder).side, BorderSide.none);
      expect(
          IconTheme.of(tester.element(chevron)).color, colors.onSurfaceVariant);
      expect(tester.getSize(supportVisual).height, 40);
      expect(profileBox.size, const Size(66, 40));
      expect(profileBox.left, 16);
      expect(avatarBox.size, const Size(28, 28));
      expect(avatarBox.topLeft - profileBox.topLeft, const Offset(6, 6));
      expect(chevronBox.size, const Size(18, 18));
      expect(chevronBox.left - avatarBox.right, 4);
      expect(profileBox.right - chevronBox.right, 10);
      expect(tester.getSize(support).height, 48);
      expect(tester.getSize(profile), const Size(66, 48));
      expect(find.text('Support test'), findsNothing);
      expect(find.byTooltip('Support test'), findsOneWidget);
      expect(tester.getCenter(supportVisual).dy,
          tester.getCenter(profileVisual).dy);
      expect(tester.getRect(profileVisual).right,
          lessThan(tester.getRect(supportVisual).left));
      expect(tester.takeException(), isNull);
    });
  }

  for (final mobile in [true, false]) {
    testWidgets(
        'profile switcher selects and opens management (mobile: $mobile)',
        (tester) async {
      final second = Profile(
        id: 'second',
        label: '🇸🇪 Second profile',
        autoUpdateDuration: const Duration(hours: 1),
        lastUpdateDate: DateTime.now().subtract(const Duration(minutes: 51)),
        subscriptionInfo:
            const SubscriptionInfo(download: 28542239, total: 1073741824),
      );
      final container = await _pumpHeader(
        tester,
        width: mobile ? 360 : 1000,
        locale: mobile ? const Locale('ru') : const Locale('en'),
        textScale: mobile ? 1.8 : 1,
        brightness: mobile ? Brightness.dark : Brightness.light,
        profileName: 'A very long profile name that must fit in the header',
        headers: {'support-email': 'help@example.com'},
        otherProfiles: [second],
      );
      final pill = find.byType(ProfileSwitcherButton);
      final profiles = mobile ? 'Профили' : 'Profiles';
      final addProfile = mobile ? 'Добавить профиль' : 'Add Profile';
      final manage = mobile ? 'Управление' : 'Manage';
      final support = find.byIcon(Icons.support_agent_rounded);
      expect(
          tester.getRect(pill).right, lessThan(tester.getRect(support).left));
      await tester.tap(pill);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), mobile ? findsOneWidget : findsNothing);
      expect(find.text(profiles), findsOneWidget);
      expect(find.text(addProfile), findsOneWidget);
      expect(find.text(mobile ? '27,22 МБ / 1 ГБ' : '27.22 MB / 1 GB'),
          findsNothing);
      expect(
          find.text(second.lastUpdateDate!.lastUpdateTimeDesc), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
      final manageButton = find.byTooltip(manage);
      final manageTarget =
          find.ancestor(of: manageButton, matching: find.byType(IconButton));
      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
      expect(find.text(manage), findsNothing);
      expect(tester.getSize(manageTarget), const Size.square(48));
      final secondRow = find
          .ancestor(
              of: find.text(second.label!), matching: find.byType(Material))
          .first;
      expect(tester.getRect(manageTarget).right,
          closeTo(tester.getRect(secondRow).right, 0.01));
      final add = find.ancestor(
          of: find.text(addProfile), matching: find.byType(FilledButton));
      final addMaterial =
          find.descendant(of: add, matching: find.byType(Material));
      final colors = Theme.of(tester.element(add)).colorScheme;
      expect(
          tester.widget<Material>(addMaterial).color,
          mobile
              ? colors.surfaceContainerHighest
              : colors.surfaceContainerHigh);
      expect(tester.getSize(addMaterial).height, 48);
      final switcherPadding = find.ancestor(
          of: add,
          matching: find.byWidgetPredicate((widget) =>
              widget is Padding &&
              widget.padding == const EdgeInsets.fromLTRB(16, 8, 16, 20)));
      expect(
          tester.getRect(switcherPadding).bottom - tester.getRect(add).bottom,
          greaterThanOrEqualTo(20));
      final secondAvatar =
          find.descendant(of: secondRow, matching: find.byType(ProfileAvatar));
      final secondAvatarMaterial =
          find.descendant(of: secondAvatar, matching: find.byType(Material));
      final inactiveAvatarColor =
          tester.widget<Material>(secondAvatarMaterial).color;
      if (!mobile) {
        expect(
            tester.widget<Material>(secondRow).color, colors.surfaceContainer);
        final popover = find
            .ancestor(of: find.text(profiles), matching: find.byType(Material))
            .first;
        expect(
            tester.widget<Material>(popover).color, colors.surfaceContainerLow);
        expect(tester.getRect(popover).top,
            greaterThanOrEqualTo(tester.getRect(pill).bottom));
        expect(tester.getRect(popover).left,
            closeTo(tester.getRect(pill).left, 1));
        await globalState.navigatorKey.currentState!.maybePop();
        await tester.pumpAndSettle();
        expect(find.text(profiles), findsNothing);
        await tester.tap(pill);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(second.label!));
      await tester.pumpAndSettle();
      expect(container.read(currentProfileIdProvider), second.id);
      expect(find.text(profiles), findsNothing);
      expect(find.text(second.label!), findsNothing);
      expect(find.byTooltip(second.label!), findsOneWidget);
      final avatar =
          find.descendant(of: pill, matching: find.byType(EmojiText));
      expect(tester.widget<EmojiText>(avatar).text, '🇸🇪');

      await tester.tap(pill);
      await tester.pumpAndSettle();
      expect(tester.widget<ProfileAvatar>(secondAvatar).isSelected, isTrue);
      expect(tester.widget<Material>(secondAvatarMaterial).color,
          isNot(inactiveAvatarColor));
      await tester.tap(find.text(addProfile));
      await tester.pumpAndSettle();
      expect(find.byType(AddProfileView), findsOneWidget);
      expect(manageButton, findsNothing);
      globalState.navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();

      await tester.tap(pill);
      await tester.pumpAndSettle();
      await tester.tap(manageButton);
      await tester.pumpAndSettle();
      expect(find.byType(ProfilesView), findsOneWidget);
      expect(
          tester
              .widget<CommonScaffold>(find
                  .ancestor(
                      of: find.byType(ProfilesView),
                      matching: find.byType(CommonScaffold))
                  .first)
              .disableBackground,
          isTrue);
      expect(find.byType(BackButtonIcon), findsOneWidget);
      expect(find.byIcon(Icons.sync), findsOneWidget);
      expect(find.byIcon(Icons.sort), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      await tester.tap(find.byType(BackButtonIcon));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilesView), findsNothing);
      expect(find.byTooltip(second.label!), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('TV offers focusable sheet methods and returns to the header',
      (tester) async {
    await _pumpHeader(tester, tv: true, headers: {
      'support-url': 'https://example.com/help',
      'support-email': 'help@example.com',
    });
    await tester.tap(find.byIcon(Icons.support_agent_rounded));
    await tester.pumpAndSettle();
    final sheet = tester
        .widget<AdaptiveSheetScaffold>(find.byType(AdaptiveSheetScaffold));
    expect(sheet.type, SheetType.tvDialog);
    expect(find.text('Website'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.byType(MenuItemButton), findsNothing);
    expect(Focus.of(tester.element(find.text('Website'))).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(find.text('Email'))).hasFocus, isTrue);
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AdaptiveSheetScaffold), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
