import 'dart:math' as math;

import 'package:gektusclashx/common/proxy_latency.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/state.dart';

double get listHeaderHeight {
  final measure = globalState.measure;
  return 20 + measure.titleMediumHeight + 4 + measure.bodyMediumHeight;
}

double getItemHeight(ProxyCardType proxyCardType) {
  final measure = globalState.measure;
  final baseHeight =
      16 + measure.bodyMediumHeight * 2 + measure.bodySmallHeight + 8 + 4;
  return switch (proxyCardType) {
    ProxyCardType.expand => baseHeight + measure.bodySmallHeight,
    ProxyCardType.shrink => baseHeight,
    ProxyCardType.min => math.max(48, baseHeight - measure.bodyMediumHeight),
    ProxyCardType.oneline => math.max(48, 16 + measure.bodyMediumHeight + 4),
  };
}

Iterable<LatencyRequest> _requests(Iterable<Proxy> proxies, String? testUrl) {
  final url = globalState.appController.getRealTestUrl(testUrl);
  return proxies.map((proxy) => (name: proxy.name, url: url));
}

Future<void> proxyDelayTest(Proxy proxy, [String? testUrl]) =>
    globalState.appController.checkLatencies(_requests([proxy], testUrl));

Future<void> delayTest(List<Proxy> proxies, [String? testUrl]) =>
    _checkAndSort(_requests(proxies, testUrl));

Future<void> checkAllGroups(List<Group> groups) => _checkAndSort(
    groups.expand((group) => _requests(group.all, group.testUrl)));

Future<void> _checkAndSort(Iterable<LatencyRequest> requests) async {
  final controller = globalState.appController;
  await controller.checkLatencies(requests);
  if (controller.context.mounted) controller.addSortNum();
}
