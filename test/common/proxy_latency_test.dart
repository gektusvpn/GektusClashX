import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/proxy_latency.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';

void main() {
  const group = Group(
      name: 'LTE',
      type: GroupType.Fallback,
      hidden: true,
      now: 'A',
      testUrl: 'lte-url');
  const request = (name: 'LTE', url: 'parent-url');
  test('nested fallback rechecks the new leaf once with its own URL', () async {
    var current = group;
    final events = <Delay>[];
    var refreshes = 0;
    await checkProxyLatencies(
      requests: [request, (name: 'default', url: 'other'), request],
      groups: () =>
          [const Group(name: 'default', type: GroupType.Selector), current],
      selected: () => {'default': 'LTE', 'LTE': 'A'},
      refresh: () async {
        expect(events.single.value, 0);
        refreshes++;
        current = group.copyWith(now: 'B');
      },
      measure: (url, name) async =>
          Delay(name: name, url: url, value: name == 'A' ? -1 : 58),
      publish: events.add,
      isCurrent: () => true,
    );
    expect(refreshes, 1);
    expect(events.map((d) => (d.name, d.url, d.value)), [
      ('A', 'lte-url', 0),
      ('A', 'lte-url', -1),
      ('B', 'lte-url', 0),
      ('B', 'lte-url', 58),
    ]);
  });
  test(
      'no repeated probe for an unchanged member, ordinary failures stay local',
      () async {
    var refreshes = 0;
    final checks = <LatencyRequest>[];
    await checkProxyLatencies(
      requests: [request, (name: 'B', url: 'x'), (name: 'B', url: 'y')],
      groups: () => [group],
      selected: () => {},
      refresh: () async {
        refreshes++;
      },
      measure: (url, name) async {
        checks.add((name: name, url: url));
        throw Exception('timeout');
      },
      publish: (_) {},
      isCurrent: () => true,
    );
    expect(refreshes, 1);
    expect(checks, [
      (name: 'A', url: 'lte-url'),
      (name: 'B', url: 'x'),
      (name: 'B', url: 'y')
    ]);
  });
  test('a profile change discards late results and cancels follow-ups',
      () async {
    var active = true;
    final events = <Delay>[];
    await checkProxyLatencies(
      requests: [request],
      groups: () => [group],
      selected: () => {},
      refresh: () async => fail('old profile refreshed'),
      measure: (url, name) async {
        active = false;
        return Delay(name: name, url: url, value: -1);
      },
      publish: events.add,
      isCurrent: () => active,
    );
    expect(events.single.value, 0);
  });
}
