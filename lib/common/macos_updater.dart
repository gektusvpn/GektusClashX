import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_release.dart';
import 'app_update.dart';

class MacOSUpdater {
  static const _channel = MethodChannel('gektusclashx/sparkle');
  // The rail, compact action area and About must all reflect the same
  // installation staged by Sparkle, including after a channel change.
  final updates = ValueNotifier<AppUpdateState?>(null);

  void bind(Future<void> Function() prepareForTermination) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'prepareForTermination':
          await prepareForTermination();
          return true;
        case 'updateReady':
          final version = call.arguments;
          updates.value = version is String && version.isNotEmpty
              ? AppUpdateState(
                  release: {'tag_name': version},
                  phase: AppUpdatePhase.readyToInstall,
                )
              : null;
          return null;
        default:
          throw MissingPluginException(call.method);
      }
    });
  }

  Future<void> configure(
          {required bool automatic, required AppUpdateChannel channel}) =>
      _channel.invokeMethod('configure', {
        'automatic': automatic,
        'channel': channel.name,
      });

  Future<void> checkOrInstall() => _channel.invokeMethod(
      updates.value == null ? 'checkForUpdates' : 'installUpdate');
}

final macOSUpdater = MacOSUpdater();
