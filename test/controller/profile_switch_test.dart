import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';

class _RecordingController extends AppController {
  _RecordingController(super.context, super.ref);
  final applied = <String?>[];
  bool confirm = true;

  @override
  Future<void> applyProfile({bool silence = false}) async {
    final profile = globalState.config.currentProfile;
    applied.add(globalState.config.currentProfileId);
    if (confirm && profile != null) {
      applyConfirmedProfileHeaders(profile);
    }
  }
}

Future<(_RecordingController, WidgetRef)> _mount(
    WidgetTester tester, Completer<bool> detection) async {
  globalState.config = const Config(
    themeProps: ThemeProps(),
    currentProfileId: 'a',
    profiles: [
      Profile(
        id: 'a',
        autoUpdateDuration: Duration(hours: 1),
        providerHeaders: {
          'gektusclashx-custom': 'update',
          'gektusclashx-settings': 'minimize',
        },
      ),
      Profile(id: 'b', autoUpdateDuration: Duration(hours: 1)),
    ],
  );
  globalState.appState = AppState(
    version: 1,
    viewSize: const Size(960, 540),
    requests: FixedList(1),
    logs: FixedList(1),
    traffics: FixedList(1),
    totalTraffic: Traffic(),
  );
  late _RecordingController controller;
  late WidgetRef widgetRef;
  await tester.pumpWidget(ProviderScope(
    overrides: [isAndroidTVProvider.overrideWith((ref) => detection.future)],
    child: Consumer(builder: (context, ref, _) {
      widgetRef = ref;
      controller = _RecordingController(context, ref);
      return const SizedBox();
    }),
  ));
  return (controller, widgetRef);
}

void main() {
  testWidgets(
      'stale header detection cannot overwrite a newly selected profile',
      (tester) async {
    final detection = Completer<bool>();
    final (controller, ref) = await _mount(tester, detection);
    final firstSwitch = controller.handleChangeProfile();
    ref.read(currentProfileIdProvider.notifier).value = 'b';
    await controller.handleChangeProfile();
    detection.complete(true);
    await firstSwitch;
    expect(ref.read(appSettingProvider).minimizeOnExit, isFalse);
    await tester.pump();
    expect(controller.applied, ['a', 'b']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('headers still apply when the selected profile is unchanged',
      (tester) async {
    final detection = Completer<bool>();
    final (controller, ref) = await _mount(tester, detection);
    final switching = controller.handleChangeProfile();
    detection.complete(true);
    await switching;
    await tester.pump();
    expect(ref.read(effectiveAppSettingProvider).minimizeOnExit, isTrue);
    expect(ref.read(effectiveAppSettingProvider).closeConnections, isFalse);
    expect(ref.read(appSettingProvider).minimizeOnExit, isFalse);
    expect(ref.read(appSettingProvider).closeConnections, isTrue);
    expect(controller.applied, ['a']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a rejected profile does not publish its headers',
      (tester) async {
    final detection = Completer<bool>()..complete(true);
    final (controller, ref) = await _mount(tester, detection);
    ref.read(currentProfileIdProvider.notifier).value = 'b';
    await controller.handleChangeProfile();
    controller.confirm = false;
    ref.read(currentProfileIdProvider.notifier).value = 'a';
    await controller.handleChangeProfile();
    await tester.pump();
    expect(controller.applied, ['b', 'a']);
    expect(ref.read(effectiveAppSettingProvider).minimizeOnExit, isFalse);
    expect(ref.read(effectiveAppSettingProvider).closeConnections, isTrue);
    expect(ref.read(appSettingProvider).minimizeOnExit, isFalse);
    expect(ref.read(appSettingProvider).closeConnections, isTrue);
  });

  testWidgets(
      'only active, confirmed managed flags overlay personal preferences',
      (tester) async {
    final (controller, ref) =
        await _mount(tester, Completer<bool>()..complete(false));
    const personal = AppSettingProps(openLogs: true, closeConnections: true);
    ref.read(appSettingProvider.notifier).value = personal;
    final profiles = ref.read(profilesProvider.notifier);
    void update(String id, Map<String, String> headers) =>
        profiles.updateProfile(id, (p) => p.copyWith(providerHeaders: headers));
    AppSettingProps effective() => ref.read(effectiveAppSettingProvider);
    const flags = {
      'gektusclashx-apply': 'managed',
      'gektusclashx-settings': 'open-logs:false; auto-launch:true',
    };
    update('b', flags);
    expect(effective().autoLaunch, isFalse);
    expect(effective().minimizeOnExit, isTrue);
    ref.read(currentProfileIdProvider.notifier).value = 'b';
    expect(effective(), personal);
    await controller.handleChangeProfile();
    expect(effective(), personal.copyWith(openLogs: false, autoLaunch: true));
    expect(globalState.config.effectiveAppSetting, effective());
    expect(globalState.config.appSetting, personal);
    expect(
        ref.read(settingManagedProvider(SubscriptionSetting.openLogs)), isTrue);
    expect(
        ref.read(settingManagedProvider(SubscriptionSetting.closeConnections)),
        isFalse);
    ref.read(appSettingProvider.notifier).value =
        personal.copyWith(overrideProviderSettings: true);
    expect(effective().openLogs, isTrue);
    expect(ref.read(settingManagedProvider(SubscriptionSetting.openLogs)),
        isFalse);
    ref.read(appSettingProvider.notifier).value = personal;
    update('b', const {'gektusclashx-apply': 'managed'});
    expect(effective(), personal);
    update('b', flags);
    expect(effective().openLogs, isFalse);
    update('b', const {});
    expect(effective(), personal);
    expect(ref.read(managedSettingsProvider), isEmpty);
    expect(globalState.config.appSetting, personal);
  });

  testWidgets('removing the last profile does not read from an empty list',
      (tester) async {
    final (controller, ref) = await _mount(tester, Completer<bool>());
    ref.read(profilesProvider.notifier).deleteProfileById('a');
    ref.read(profilesProvider.notifier).deleteProfileById('b');
    await controller.handleChangeProfile();
    expect(controller.applied, ['a']);
    expect(tester.takeException(), isNull);
  });
}
