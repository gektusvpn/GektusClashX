import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/desktop_start.dart';

void main() {
  test('failed local binds are retried twice with increasing delays', () async {
    final replies = <Object>[
      {'status': 'port', 'port': 7890},
      {'status': 'tun'},
      {'status': 'ready'},
    ];
    final delays = <Duration>[];
    final logs = <String>[];
    final result = await startDesktopListeners(
      start: () async => replies.removeAt(0),
      wait: (duration) async => delays.add(duration),
      log: logs.add,
    );
    expect(result.status, ListenerStatus.ready);
    expect(delays, hasLength(2));
    expect(delays.last, greaterThan(delays.first));
    expect(logs.first, contains('port=7890'));
    expect(logs.last, contains('attempt=3 status=ready'));
  });

  test('exhaustion preserves the port for the retry dialog', () async {
    var attempts = 0;
    final result = await startDesktopListeners(
      start: () async {
        attempts++;
        return {'status': 'port', 'port': 7890};
      },
      wait: (_) async {},
      log: (_) {},
    );
    expect(attempts, 3);
    expect(result, (status: ListenerStatus.port, port: 7890));
  });

  test('stop or profile change cancels a pending retry', () async {
    var current = true;
    var attempts = 0;
    final result = await startDesktopListeners(
      start: () async {
        attempts++;
        return {'status': 'tun'};
      },
      isCurrent: () => current,
      wait: (_) async {
        current = false;
      },
      log: (_) {},
    );
    expect(attempts, 1);
    expect(result.status, ListenerStatus.cancelled);
  });

  test('old cores, missing config and unacknowledged operations do not loop',
      () async {
    for (final reply in [
      null,
      false,
      true,
      {'status': 'config'},
      {'status': 'port', 'port': 0}
    ]) {
      final result = await startDesktopListeners(
        start: () async => reply,
        wait: (_) async => fail('unexpected retry'),
        log: (_) {},
      );
      expect(
          result.status,
          reply == true
              ? ListenerStatus.ready
              : reply is Map && reply['status'] == 'config'
                  ? ListenerStatus.config
                  : ListenerStatus.unavailable);
    }
  });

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
