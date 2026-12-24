import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/lib.dart';
import 'package:gektusclashx/l10n/l10n.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('VPN action uses the current app language even before the first frame',
      () async {
    const channel = MethodChannel('com.gektus.clashx/service');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final updates = <Map<String, dynamic>>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'init':
          return '';
        case 'invokeAction':
          // The bridge announces UI activity on startup.
          return call.arguments;
        case 'updateNotificationParams':
          updates.add(jsonDecode(call.arguments as String));
          return true;
        default:
          throw MissingPluginException(call.method);
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final bridge = ClashLib();
    for (final locale in const [
      Locale('ru'),
      Locale('en'),
      Locale('ja'),
      Locale('zh', 'CN'),
      Locale('ru'),
    ]) {
      final strings = await AppLocalizations.load(locale);
      await bridge.updateNotificationParams(title: 'Local');
      expect(updates.removeLast(), {
        'title': 'Local',
        'stopText': strings.disableVpn,
        'locale': locale.toLanguageTag(),
      });
    }
    expect(AppLocalizations.current.disableVpn, 'Выключить');
  });
}
