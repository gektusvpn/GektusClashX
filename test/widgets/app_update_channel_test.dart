import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/clash/interface.dart';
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
import 'package:gektusclashx/widgets/sheet.dart';
import 'package:gektusclashx/widgets/side_sheet.dart';

class _StoppedCore extends Fake implements ClashHandlerInterface {
  @override
  String getCoreVersion() => '';
}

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

  Future<void> mount(WidgetTester tester,
      {bool showCheck = false, bool showSheet = false}) async {
    clashCore.clashInterface = _StoppedCore();
    globalState.appVersionTag = '1.0.0-pre.1';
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
                if (showSheet)
                  TextButton(
                    onPressed: () => showExtend<void>(context,
                        builder: (_, type) => AdaptiveSheetScaffold(
                              title: AppLocalizations.current.about,
                              type: type,
                              body: const AboutView(),
                            )),
                    child: const Text('About'),
                  )
                else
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

  testWidgets(
      'About shows the release tag and one local result in the modal sheet',
      (tester) async {
    await mount(tester, showSheet: true);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    final sheet = find.byType(SideSheet);
    expect(sheet, findsOneWidget);
    final panel = tester.widget<Material>(
        find.descendant(of: sheet, matching: find.byType(Material)).first);
    expect(panel.shape, const RoundedRectangleBorder());
    expect(find.text('1.0.0-pre.1'), findsOneWidget);
    expect(find.text(AppLocalizations.current.updateChannelDescription),
        findsNothing);
    final check = find.text(AppLocalizations.current.checkUpdate);
    expect(ScaffoldMessenger.of(tester.element(check)),
        isNot(same(ScaffoldMessenger.of(controller.context))));
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pump();
    controller.result.complete(null);
    await tester.pumpAndSettle();
    final message = find.text(AppLocalizations.current.checkUpdateError);
    expect(message, findsOneWidget);
    expect(find.descendant(of: sheet, matching: message), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(message, findsNothing);
  });

  testWidgets('dismissing About drops a late check result', (tester) async {
    await mount(tester, showSheet: true);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    final check = find.text(AppLocalizations.current.checkUpdate);
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pump();
    expect(controller.calls, 1);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    controller.result.complete(null);
    await tester.pumpAndSettle();
    expect(find.text(AppLocalizations.current.checkUpdateError), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('check failures are localized and cleared on channel change',
      (tester) async {
    await mount(tester, showCheck: true);
    await tester.tap(find.text(AppLocalizations.current.checkUpdate));
    await tester.pump();
    controller.result.completeError(StateError('private transport details'));
    await tester.pumpAndSettle();
    final message = find.text(AppLocalizations.current.appUpdateCheckFailed);
    expect(message, findsOneWidget);
    expect(find.textContaining('private transport details'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.text('Update channel'));
    await tester.pumpAndSettle();
    expect(find.text(AppLocalizations.current.updateChannelDescription),
        findsOneWidget);
    final choices = find.byType(RadioListTile<AppUpdateChannel>);
    expect(choices, findsNWidgets(2));
    expect(
        tester.getTopLeft(choices.last).dy -
            tester.getBottomLeft(choices.first).dy,
        6);
    expect(find.text(AppLocalizations.current.updateChannelStableDescription),
        findsOneWidget);
    await tester.tap(find.text('Testing'));
    await tester.pumpAndSettle();
    expect(message, findsNothing);
  });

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

  testWidgets('channel choices remain visible with large text on a phone',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(tester);
    await tester.tap(find.text('Update channel'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    for (final label in ['Stable', 'Testing']) {
      expect(
          find.descendant(of: dialog, matching: find.text(label)).hitTestable(),
          findsOneWidget);
    }
    await tester.tap(find.text('Testing'));
    await tester.pumpAndSettle();
    expect(settingsRef.read(appSettingProvider).updateChannel,
        AppUpdateChannel.testing);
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
    final checking = pendingController.checkAppUpdate();
    settingsRef.read(appSettingProvider.notifier).updateState(
        (state) => state.copyWith(updateChannel: AppUpdateChannel.testing));
    pendingController.result.completeError(StateError('old request failed'));
    await checking;
    expect(pendingController.appUpdateState.value, isNull);
    expect(tester.takeException(), isNull);
  });
}
