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

}
