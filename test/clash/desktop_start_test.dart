import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/desktop_start.dart';

void main() {
  test('delayed helper socket wins even after losing the HTTP response',
      () async {
    final socket = Completer<void>();
    final start = startWithWindowsHelper(
      requestStart: () async => HelperLaunch.unknown,
      connected: socket.future,
      log: (_) {},
    );
    await Future<void>.delayed(Duration.zero);
    socket.complete();
    expect(await start, isTrue);
  });

  test('a live IPC connection does not wait for a stalled HTTP response',
      () async {
    final response = Completer<HelperLaunch>();
    expect(
        await startWithWindowsHelper(
          requestStart: () => response.future,
          connected: Future.value(),
          log: (_) {},
        ),
        isTrue);
    response.complete(HelperLaunch.unknown);
  });

  test('local fallback only on explicit refusal, never on missing IPC',
      () async {
    for (final state in HelperLaunch.values) {
      final start = startWithWindowsHelper(
        requestStart: () async => state,
        connected: Completer<void>().future,
        timeout: Duration.zero,
        log: (_) {},
      );
      if (state == HelperLaunch.rejected) {
        expect(await start, isFalse);
      } else {
        await expectLater(start, throwsA(isA<TimeoutException>()));
      }
    }
  });
}
