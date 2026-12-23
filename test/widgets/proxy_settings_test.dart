import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/setting.dart';
import 'package:gektusclashx/widgets/settings_group.dart';

import '../support/news_test_app.dart';

void main() {
  test('new layouts use two lines without rewriting explicit card sizes', () {
    expect(defaultProxiesStyle.cardType, ProxyCardType.min);
    expect(ProxiesStyle.fromJson({}).cardType, ProxyCardType.min);
    for (final type in ProxyCardType.values) {
      expect(ProxiesStyle.fromJson({'cardType': type.name}).cardType, type);
    }
  });

  testWidgets('a fresh profile can customize locations without a view header',
      (tester) async {
    initializeNewsTestState();
    await AppLocalizations.load(const Locale('ru'));
    final font = FontLoader('GoogleSansFlex')
      ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'));
    await tester.runAsync(font.load);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const profile = Profile(
        id: 'a',
        autoUpdateDuration: Duration(days: 1),
        providerHeaders: {'gektusclashx-custom': 'update'});
    globalState.config = const Config(
        themeProps: ThemeProps(), currentProfileId: 'a', profiles: [profile]);
    await tester.pumpWidget(ProviderScope(
      overrides: [isAndroidTVProvider.overrideWith((ref) async => false)],
      child: MaterialApp(
          theme: ThemeData(fontFamily: 'GoogleSansFlex'),
          home: const Scaffold(body: ProxiesSetting())),
    ));
    await tester.pumpAndSettle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(ProxiesSetting)));
    final strings = AppLocalizations.current;
    final toggle =
        find.widgetWithText(SwitchListTile, strings.customLocationsView);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(container.read(locationsStyleProvider).cardType, ProxyCardType.min);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final loose = find.text(strings.loose);
    for (final label in [strings.standard, strings.tight]) {
      expect(tester.getCenter(find.text(label)).dy, tester.getCenter(loose).dy);
    }
    await tester.ensureVisible(loose);
    await tester.tap(loose);
    await tester.pumpAndSettle();
    expect(container.read(locationsStyleProvider).layout, ProxiesLayout.loose);
    expect(container.read(proxiesStyleSettingProvider).layout,
        ProxiesLayout.standard);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
        container.read(locationsStyleProvider).layout, ProxiesLayout.standard);
    expect(tester.takeException(), isNull);
  });

  test('saved personal layouts from previous versions stay enabled', () {
    const profile = Profile(
        id: 'legacy',
        autoUpdateDuration: Duration(days: 1),
        proxiesViewOverride: ProxiesStyle(cardType: ProxyCardType.oneline));
    final json = jsonDecode(jsonEncode(profile)) as Map<String, dynamic>
      ..remove('useProxiesViewOverride');
    expect(Profile.fromJson(json).activeLocationsView?.cardType,
        ProxyCardType.oneline);
  });

  for (final reduce in [true, false]) {
    testWidgets('press changes only the target shape, reduced motion $reduce',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MediaQuery(
                  data: MediaQueryData(disableAnimations: reduce),
                  child: SettingsChoices<int>(
                      value: 0,
                      labels: const {0: 'A', 1: 'B'},
                      onChanged: (_) {})))));
      final target = find.widgetWithText(FilledButton, 'A');
      final other = find.widgetWithText(FilledButton, 'B');
      final initialBounds = tester.getRect(other);
      double radius() =>
          ((tester.widget<FilledButton>(target).style!.shape!.resolve({})!
                      as RoundedRectangleBorder)
                  .borderRadius as BorderRadius)
              .topRight
              .x;
      final initial = radius();
      final gesture = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getRect(other), initialBounds);
      expect(radius(), reduce ? equals(initial) : lessThan(initial));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(radius(), initial);
    });
  }

  for (final direction in TextDirection.values) {
    testWidgets('settings choices keep outer edges on press in $direction',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Directionality(
        textDirection: direction,
        child: SettingsChoices<int>(
            value: 1,
            labels: const {0: 'A', 1: 'B', 2: 'C'},
            onChanged: (_) {}),
      ))));
      final buttons = find.byType(FilledButton);
      (double, double) radii(int index) {
        final style = tester.widget<FilledButton>(buttons.at(index)).style!;
        final border = style.shape!.resolve({})! as RoundedRectangleBorder;
        final r = border.borderRadius.resolve(direction);
        return direction == TextDirection.ltr
            ? (r.topLeft.x, r.topRight.x)
            : (r.topRight.x, r.topLeft.x);
      }

      expect(radii(0), (24.0, 8.0));
      expect(radii(1), (24.0, 24.0));
      expect(radii(2), (8.0, 24.0));
      final touch = await tester.startGesture(tester.getCenter(buttons.first));
      await tester.pumpAndSettle();
      expect(radii(0), (24.0, 4.0));
      expect(radii(1), (24.0, 24.0));
      await touch.cancel();
      await tester.pumpAndSettle();
      expect(radii(0), (24.0, 8.0));
    });
  }

  testWidgets(
      'location choices persist per profile until reset to the latest header',
      (tester) async {
    initializeNewsTestState();
    await AppLocalizations.load(const Locale('en'));
    const profile = Profile(
        id: 'a',
        autoUpdateDuration: Duration(days: 1),
        providerHeaders: {
          'gektusclashx-custom': 'update',
          'gektusclashx-view': 'card:expand'
        });
    globalState.config = const Config(
        themeProps: ThemeProps(), currentProfileId: 'a', profiles: [profile]);
    await tester.pumpWidget(ProviderScope(
      overrides: [isAndroidTVProvider.overrideWith((ref) async => false)],
      child: const MaterialApp(
          localizationsDelegates: [AppLocalizations.delegate],
          home: Scaffold(body: ProxiesSetting())),
    ));
    await tester.pumpAndSettle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(ProxiesSetting)));
    final base = container.read(proxiesStyleSettingProvider);
    expect(
        container.read(locationsStyleProvider).cardType, ProxyCardType.expand);
    final toggle = find.widgetWithText(
        SwitchListTile, AppLocalizations.current.customLocationsView);
    final choice = find.widgetWithText(
        SwitchListTile, AppLocalizations.current.showProxyDetails);
    SwitchListTile details() => tester.widget<SwitchListTile>(choice);
    expect(details().onChanged, isNull);
    expect(details().value, isTrue);
    expect(
        tester
            .widget<SwitchListTile>(
                find.byKey(const ValueKey('group-icons-switch')))
            .onChanged,
        isNull);
    expect(container.read(currentProfileProvider)!.proxiesViewOverride, isNull);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    final updated = container.read(currentProfileProvider)!;
    final restored = Profile.fromJson(jsonDecode(jsonEncode(updated)));
    expect(restored.proxiesViewOverride?.cardType, ProxyCardType.oneline);
    expect(restored.proxiesViewOverride?.cardTypeWithDetails,
        ProxyCardType.expand);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(
        container.read(locationsStyleProvider).cardType, ProxyCardType.expand);
    container.read(profilesProvider.notifier).updateProfile(
        'a',
        (p) => p.copyWith(providerHeaders: {
              ...profile.providerHeaders,
              'gektusclashx-view': 'card:oneline'
            }));
    await tester.pumpAndSettle();
    expect(
        container.read(locationsStyleProvider).cardType, ProxyCardType.expand);
    final icons = find.byKey(const ValueKey('group-icons-switch'));
    await tester.ensureVisible(icons);
    expect(find.text(AppLocalizations.current.groupIcons), findsOneWidget);
    await tester.tap(icons);
    await tester.pumpAndSettle();
    expect(container.read(locationsStyleProvider).iconStyle,
        ProxiesIconStyle.none);
    expect(find.text(AppLocalizations.current.groupIcons), findsNothing);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
        container.read(locationsStyleProvider).cardType, ProxyCardType.oneline);
    expect(container.read(proxiesStyleSettingProvider), base);
    expect(details().value, isFalse);
    expect(details().onChanged, isNull);
    final paused = Profile.fromJson(
        jsonDecode(jsonEncode(container.read(currentProfileProvider))));
    expect(paused.activeLocationsView, isNull);
    expect(paused.proxiesViewOverride?.cardType, ProxyCardType.expand);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
        container.read(locationsStyleProvider).cardType, ProxyCardType.expand);
    expect(container.read(locationsStyleProvider).iconStyle,
        ProxiesIconStyle.none);
    final reset = find.text(AppLocalizations.current.proxyLayoutReset);
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(container.read(currentProfileProvider)!.proxiesViewOverride, isNull);
    expect(
        container.read(locationsStyleProvider).cardType, ProxyCardType.oneline);
  });
}
