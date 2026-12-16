import 'package:collection/collection.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';

typedef LatencyRequest = ({String name, String url});

/// Resolve both the displayed delay and manual checks through the same path.
/// Hidden groups are present in the full snapshot even outside global mode.
({ProxyCardState card, bool fallback}) resolveProxyTarget(
    List<Group> groups, SelectedMap selected, String proxyName) {
  var name = proxyName;
  var fallback = false;
  String? url;
  for (var depth = 0; depth <= 16 && name.isNotEmpty; depth++) {
    final group = groups.getGroup(name);
    if (group == null) break;
    final next = group.getCurrentSelectedName(selected[name] ?? '');
    if (next.isEmpty || next == name) break;
    if (group.type == GroupType.Fallback) fallback = true;
    name = next;
    url = group.testUrl;
  }
  return (
    card: ProxyCardState(proxyName: name, testUrl: url),
    fallback: fallback
  );
}

/// The core changes Fallback.now after a failed URL test. Only follow the
/// actual selection, never assign another server's result to this target.
Future<void> checkProxyLatencies({
  required Iterable<LatencyRequest> requests,
  required List<Group> Function() groups,
  required SelectedMap Function() selected,
  required Future<void> Function() refresh,
  required Future<Delay> Function(String, String) measure,
  required void Function(Delay) publish,
  required bool Function() isCurrent,
}) async {
  final tested = <LatencyRequest>{};
  var pending = requests.toSet();
  // Bound automatic follow-ups even if the service has hundreds of members.
  for (var round = 0; round < 3 && pending.isNotEmpty && isCurrent(); round++) {
    final snapshot = groups();
    final selection = selected();
    final probes = <LatencyRequest, List<LatencyRequest>>{};
    for (final request in pending) {
      final target = resolveProxyTarget(snapshot, selection, request.name);
      final name = target.card.proxyName;
      final url = target.card.testUrl;
      final key =
          (name: name, url: url == null || url.isEmpty ? request.url : url);
      if (name.isEmpty || tested.contains(key)) continue;
      final follow = probes.putIfAbsent(key, () => []);
      if (target.fallback) follow.add(request);
    }
    tested.addAll(probes.keys);
    pending = {};
    final fallbackFailures = <Delay>[];
    for (final batch in probes.entries.toList().slices(50)) {
      if (!isCurrent()) return;
      await Future.wait(batch.map((entry) async {
        final key = entry.key;
        final delay = Delay(name: key.name, url: key.url, value: 0);
        publish(delay);
        int? result;
        try {
          result = (await measure(key.url, key.name)).value;
        } catch (_) {
          result = -1;
        }
        if (!isCurrent()) return;
        final failed = result == null || result <= 0;
        final measured = delay.copyWith(value: failed ? -1 : result);
        if (failed && entry.value.isNotEmpty) {
          // Leave the loading state in place until the card can resolve
          // the new member. A timeout belongs to the old member only.
          pending.addAll(entry.value);
          fallbackFailures.add(measured);
        } else {
          publish(measured);
        }
      }));
    }
    if (pending.isNotEmpty && isCurrent()) {
      await refresh();
      if (!isCurrent()) return;
      fallbackFailures.forEach(publish);
    }
  }
}
