import 'dart:async';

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
