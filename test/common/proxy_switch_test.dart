import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/function.dart';
import 'package:gektusclashx/common/proxy_switch_intents.dart';
import 'package:gektusclashx/models/proxy_switch.dart';

void main() {
  testWidgets('debounce coalesces one group and leaves another independent',
      (tester) async {
    final picks = <String>[];
    Debouncer()
      ..call(('profile', 'first'), () => picks.add('A'))
      ..call(('profile', 'second'), () => picks.add('Other'))
      ..call(('profile', 'first'), () => picks.add('B'))
      ..call(('profile', 'first'), () => picks.add('C'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(picks, ['Other', 'C']);
  });

  test('an older response and an intent from a previous profile are stale', () {
    final intents = ProxySwitchIntents();
    final old = intents.begin('p', 'first');
    final other = intents.begin('p', 'second');
    final newest = intents.begin('p', 'first');
    intents.finish('p', 'first', old);
    expect(intents.isCurrent('p', 'first', old), false);
    expect(intents.isCurrent('p', 'first', newest), true);
    expect(intents.isCurrent('p', 'second', other), true);
    intents.retainProfile('other-profile');
    expect(intents.isCurrent('p', 'first', newest), false);
    expect(intents.isCurrent('p', 'second', other), false);
  });

  test(
      'a lost answer queries the receipt once without resending or closing again',
      () async {
    for (final status in ['accepted', 'unknown', 'rejected']) {
      var sends = 0;
      var reads = 0;
      final result = await resolveProxySwitch(
        send: () async {
          sends++;
          return null;
        },
        lookup: () async {
          reads++;
          return ProxySwitchResult.decode(
            '{"status":"$status","cleanup":"closed","selected":"B"}',
          );
        },
      );
      expect(sends, 1);
      expect(reads, 1);
      expect(result?.status, status);
    }
  });

  test('mode change and partial close failure are separate results', () {
    final pin = ProxySwitchResult.decode(
      '{"status":"accepted","mode-changed":true,"current":"A","selected":"A"}',
    );
    expect(pin?.modeChanged, true);
    expect(pin?.routeChanged, false);
    final changed = ProxySwitchResult.decode(
      '{"status":"accepted","route-changed":true,"cleanup":"close-failed"}',
    );
    expect(changed?.accepted, true);
    expect(changed?.cleanup, 'close-failed');
  });
}
