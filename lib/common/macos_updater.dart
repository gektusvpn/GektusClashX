import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_release.dart';

class MacOSUpdater {
  static const _channel = MethodChannel('gektusclashx/sparkle');
  final ready = ValueNotifier(false);

  void bind(Future<void> Function() prepareForTermination) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'prepareForTermination':
          await prepareForTermination();
          return true;
        case 'updateReady':
          ready.value = call.arguments == true;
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

  Future<void> checkOrInstall() =>
      _channel.invokeMethod(ready.value ? 'installUpdate' : 'checkForUpdates');
}

final macOSUpdater = MacOSUpdater();
