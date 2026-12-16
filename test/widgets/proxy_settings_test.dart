import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/setting.dart';

import '../support/news_test_app.dart';

void main() {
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
    final choice =
        find.widgetWithText(ChoiceChip, AppLocalizations.current.min);
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    final updated = container.read(currentProfileProvider)!;
    final restored = Profile.fromJson(jsonDecode(jsonEncode(updated)));
    expect(restored.proxiesViewOverride?.cardType, ProxyCardType.min);
    container.read(profilesProvider.notifier).updateProfile(
        'a',
        (p) => p.copyWith(providerHeaders: {
              ...profile.providerHeaders,
              'gektusclashx-view': 'card:oneline'
            }));
    await tester.pumpAndSettle();
    expect(container.read(locationsStyleProvider).cardType, ProxyCardType.min);
    final toggle = find.byType(SwitchListTile);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
        container.read(locationsStyleProvider).cardType, ProxyCardType.oneline);
    expect(container.read(proxiesStyleSettingProvider), base);
  });
}
