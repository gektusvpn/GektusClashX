import 'dart:async';

enum ListenerStatus { ready, port, tun, config, unavailable, cancelled }

typedef ListenerResult = ({ListenerStatus status, int? port});

// A separately installed older core still returns a boolean.
ListenerResult decodeListenerResult(Object? reply) => switch (reply) {
      true || {'status': 'ready'} => (status: ListenerStatus.ready, port: null),
      {'status': 'port', 'port': final int port}
          when port > 0 && port <= 65535 =>
        (status: ListenerStatus.port, port: port),
      {'status': 'tun'} => (status: ListenerStatus.tun, port: null),
      {'status': 'config'} => (status: ListenerStatus.config, port: null),
      _ => (status: ListenerStatus.unavailable, port: null),
    };

/// A bind failure is already rolled back by the core. Never replay an
/// unacknowledged IPC operation or restart a VPN because a remote probe failed.
Future<ListenerResult> startDesktopListeners({
  required Future<Object?> Function() start,
  required void Function(String) log,
  bool Function()? isCurrent,
  Future<void> Function(Duration) wait = Future<void>.delayed,
}) async {
  const delays = [Duration(milliseconds: 350), Duration(seconds: 1)];
  for (var attempt = 0;; attempt++) {
    if (isCurrent?.call() == false) {
      return (status: ListenerStatus.cancelled, port: null);
    }
    final timer = Stopwatch()..start();
    final result = decodeListenerResult(await start());
    log('listeners attempt=${attempt + 1} status=${result.status.name}'
        '${result.port == null ? "" : " port=${result.port}"}'
        ' elapsed=${timer.elapsedMilliseconds}ms');
    if (attempt == delays.length ||
        (result.status != ListenerStatus.port &&
            result.status != ListenerStatus.tun)) {
      return result;
    }
    await wait(delays[attempt]);
  }
}

enum HelperLaunch { accepted, rejected, unknown }

/// A missing HTTP response does not imply the helper failed to spawn the
/// child. Only a definite rejection allows a local fallback.
Future<bool> startWithWindowsHelper({
  required Future<HelperLaunch> Function() requestStart,
  required Future<void> connected,
  required void Function(String) log,
  Duration timeout = const Duration(seconds: 10),
}) async {
  final timer = Stopwatch()..start();
  final result = await Future.any([
    requestStart(),
    connected.then((_) => HelperLaunch.accepted),
  ]);
  log('helper.start ${result.name} elapsed=${timer.elapsedMilliseconds}ms');
  if (result == HelperLaunch.rejected) return false;
  await connected.timeout(timeout);
  log('helper.connected elapsed=${timer.elapsedMilliseconds}ms');
  return true;
}
