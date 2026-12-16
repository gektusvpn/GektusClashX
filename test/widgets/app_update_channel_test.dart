import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/app_release.dart';
import 'package:gektusclashx/common/app_update.dart';
import 'package:gektusclashx/common/common.dart' show FixedList;
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/about.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';

class _PendingController extends AppController {
  _PendingController(super.context, super.ref);
  final result = Completer<Map<String, dynamic>?>();
  AppUpdateChannel? requestedChannel;
  int calls = 0;

  @override
  Future<Map<String, dynamic>?> fetchAppUpdate(AppUpdateChannel channel) {
    calls++;
    requestedChannel = channel;
    return result.future;
  }
}

void main() {
  late _PendingController controller;
  late WidgetRef settingsRef;

  Future<void> mount(WidgetTester tester, {bool showCheck = false}) async {
    globalState.config = const Config(themeProps: ThemeProps());
    globalState.appState = AppState(
      version: 1,
      viewSize: const Size(800, 600),
      requests: FixedList(1),
      logs: FixedList(1),
      traffics: FixedList(1),
      totalTraffic: Traffic(),
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [isAndroidTVProvider.overrideWith((ref) async => false)],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Consumer(builder: (context, ref, _) {
          settingsRef = ref;
          ref.watch(appSettingProvider);
          controller = _PendingController(context, ref);
          globalState.appController = controller;
          return Scaffold(
            body: Column(
              children: [
                const UpdateChannelItem(),
                if (showCheck) const CheckAppUpdateItem(),
              ],
            ),
          );
        }),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('manual update check stays in its row and ignores repeat taps',
      (tester) async {
    await mount(tester, showCheck: true);
    final check = find.text(AppLocalizations.current.checkUpdate);
    final pendingController = controller;
    await tester.tap(check);
    await tester.pump();
    expect(find.byIcon(Icons.update), findsOneWidget);
    await tester.tap(check);
    expect(pendingController.calls, 1);
    await tester.pump(const Duration(milliseconds: 201));
    expect(find.byType(ExpressiveLoadingIndicator), findsOneWidget);
    expect(find.bySemanticsLabel(AppLocalizations.current.checking),
        findsOneWidget);
    expect(find.text(AppLocalizations.current.updateChannel).hitTestable(),
        findsOneWidget);
    pendingController.result.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    expect(find.byIcon(Icons.update), findsOneWidget);
    expect(
        find.text(AppLocalizations.current.checkUpdateError), findsOneWidget);
  });

  testWidgets('channel can be changed with provider overrides disabled',
      (tester) async {
    await mount(tester);
    expect(
        settingsRef.read(appSettingProvider).overrideProviderSettings, isFalse);
    await tester.tap(find.text('Update channel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Testing'));
    await tester.pumpAndSettle();
    expect(settingsRef.read(appSettingProvider).updateChannel,
        AppUpdateChannel.testing);
    expect(
        globalState.config.appSetting.updateChannel, AppUpdateChannel.testing);
  });

  testWidgets('switch clears offered update and ignores pending response',
      (tester) async {
    await mount(tester);
    final pendingController = controller;
    final checking = pendingController.checkAppUpdate();
    expect(pendingController.requestedChannel, AppUpdateChannel.stable);
    pendingController.appUpdateState.value =
        AppUpdateState.available(const {'tag_name': 'v0.6.0'});
    settingsRef.read(appSettingProvider.notifier).updateState(
        (state) => state.copyWith(updateChannel: AppUpdateChannel.testing));
    expect(pendingController.appUpdateState.value, isNull);
    pendingController.result.complete({'tag_name': 'v0.6.0'});
    await checking;
    expect(pendingController.appUpdateState.value, isNull);
  });

  testWidgets(
      'switching back does not revive a result from the original channel',
      (tester) async {
    await mount(tester);
    final pendingController = controller;
    final checking = pendingController.checkAppUpdate();
    for (final channel in [AppUpdateChannel.testing, AppUpdateChannel.stable]) {
      settingsRef
          .read(appSettingProvider.notifier)
          .updateState((state) => state.copyWith(updateChannel: channel));
    }
    pendingController.result.complete({'tag_name': 'v0.6.0'});
    await checking;
    expect(pendingController.appUpdateState.value, isNull);
  });

  testWidgets('switch ignores errors from an obsolete check', (tester) async {
    await mount(tester);
    final pendingController = controller;
    final checking = pendingController.checkAppUpdate(handleError: true);
    settingsRef.read(appSettingProvider.notifier).updateState(
        (state) => state.copyWith(updateChannel: AppUpdateChannel.testing));
    pendingController.result.completeError(StateError('old request failed'));
    await checking;
    expect(pendingController.appUpdateState.value, isNull);
    expect(tester.takeException(), isNull);
  });
}
