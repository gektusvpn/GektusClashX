import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/proxy_latency.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';

const proxyGridGap = 8.0;

final _flag = RegExp(r'^[\u{1F1E6}-\u{1F1FF}]{2}', unicode: true);

/// Omit a repeated prefix only when the flag and suffix identify one proxy.
Map<String, String> compactProxyTitles(Iterable<String> names) {
  final prefixes = <String, int>{};
  final candidates = <String, String?>{};
  final originals = names.toSet();
  for (final name in originals) {
    final separator = name.lastIndexOf('|');
    if (separator <= 0) continue;
    final flag = _flag.stringMatch(name);
    final suffix = name.substring(separator + 1).trim();
    if (flag == null || suffix.isEmpty) continue;
    final prefix = name.substring(0, separator).trimRight();
    prefixes.update(prefix, (count) => count + 1, ifAbsent: () => 1);
    candidates.update('$flag $suffix', (_) => null, ifAbsent: () => name);
  }
  final titles = <String, String>{};
  candidates.forEach((title, name) {
    if (name == null) return;
    final prefix = name.substring(0, name.lastIndexOf('|')).trimRight();
    if (prefixes[prefix]! > 1 && !originals.contains(title)) {
      titles[name] = title;
    }
  });
  return titles;
}

TextStyle proxyLatencyStyle(BuildContext context) =>
    Theme.of(context).textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

double _gridInsets(ProxiesType type) => type == ProxiesType.list ? 48 : 32;

int proxyGridColumns(BuildContext context, double contentWidth,
    ProxiesLayout layout, ProxyCardType cardType, ProxiesType type) {
  final width = contentWidth - _gridInsets(type);
  final scale = MediaQuery.textScalerOf(context);
  final painter = TextPainter(
    text: TextSpan(
        text: appLocalizations.proxyLatencyValue(88888),
        style: proxyLatencyStyle(context)),
    textDirection: Directionality.of(context),
    textScaler: scale,
  )..layout();
  // In one line the name shares space with latency and a possible pin.
  // Reserve the pin before selection so the grid does not jump on tap.
  final singleLine = cardType == ProxyCardType.oneline;
  final minimum = 24 +
      8 +
      (singleLine ? 32 : 0) +
      (singleLine ? 6 : 4) * scale.scale(14) +
      painter.width.ceil();
  painter.dispose();
  final limit =
      math.max(1, ((width + proxyGridGap) / (minimum + proxyGridGap)).floor());
  final standard = math.max(2, (width / 210).round());
  final preferred = switch (layout) {
    ProxiesLayout.loose => standard - 1,
    ProxiesLayout.standard => standard,
    ProxiesLayout.tight => standard + 1,
  };
  return math.min(preferred, limit);
}

/// The routing decision comes from the core. Pending requests must not be
/// presented as a confirmed pin.
class ProxyGroupSelection extends ConsumerWidget {
  const ProxyGroupSelection(
      {super.key, required this.name, required this.type});
  final String name;
  final GroupType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (type == GroupType.Selector) return const SizedBox.shrink();
    final pinned = type.isComputedSelected &&
        (ref.watch(getProxyNameProvider(name))?.isNotEmpty ?? false);
    final strings = appLocalizations;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
              !type.isComputedSelected
                  ? strings.proxyGroupReadOnly
                  : pinned
                      ? strings.proxyPinned
                      : strings.auto,
              style: context.textTheme.labelLarge
                  ?.copyWith(color: context.colorScheme.onSurfaceVariant)),
          if (pinned)
            TextButton.icon(
              onPressed: ref.watch(pendingProxyProvider(name)) != null
                  ? null
                  : () => unawaited(
                      globalState.appController.changeProxy(name, '')),
              icon: const Icon(Icons.auto_mode_rounded),
              label: Text(strings.proxyRestoreAuto),
            ),
        ],
      ),
    );
  }
}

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
