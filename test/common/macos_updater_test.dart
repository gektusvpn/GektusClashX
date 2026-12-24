import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/app_release.dart';
import 'package:gektusclashx/common/app_update.dart';
import 'package:gektusclashx/common/macos_updater.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('gektusclashx/sparkle');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  late MacOSUpdater updater;

  Future<Object?> fromNative(String method, [Object? args]) async {
    final response = Completer<Object?>();
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, args)),
      (data) => response.complete(channel.codec.decodeEnvelope(data!)),
    );
    return response.future;
  }

  setUp(() {
    updater = MacOSUpdater();
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    channel.setMethodCallHandler(null);
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('passes the effective auto check setting and selected channel',
      () async {
    await updater.configure(automatic: true, channel: AppUpdateChannel.testing);
    await updater.configure(automatic: false, channel: AppUpdateChannel.stable);
    expect(calls.map((c) => c.method), ['configure', 'configure']);
    expect(calls.map((c) => c.arguments), [
      {'automatic': true, 'channel': 'testing'},
      {'automatic': false, 'channel': 'stable'},
    ]);
  });

  test('a staged update can be installed without another lookup', () async {
    updater.bind(() async {});
    await updater.checkOrInstall();
    await fromNative('updateReady', '1.0.0-pre.3');
    expect(updater.updates.value?.phase, AppUpdatePhase.readyToInstall);
    expect(updater.updates.value?.version, '1.0.0-pre.3');
    await updater.checkOrInstall();
    await fromNative('updateReady');
    expect(updater.updates.value, isNull);
    await updater.checkOrInstall();
    expect(calls.map((c) => c.method),
        ['checkForUpdates', 'installUpdate', 'checkForUpdates']);
  });

  test('termination waits for Flutter cleanup', () async {
    final cleanup = Completer<void>();
    updater.bind(() => cleanup.future);
    var replied = false;
    final result =
        fromNative('prepareForTermination').whenComplete(() => replied = true);
    await Future<void>.delayed(Duration.zero);
    expect(replied, isFalse);
    cleanup.complete();
    expect(await result, isTrue);
  });
}
