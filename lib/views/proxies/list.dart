import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/motion.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/providers/state.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/widgets.dart';

import 'card.dart';
import 'common.dart';

typedef GroupNameProxiesMap = Map<String, List<Proxy>>;

class ProxiesListView extends StatefulWidget {
  const ProxiesListView({super.key});

  @override
  State<ProxiesListView> createState() => _ProxiesListViewState();
}

class _ProxiesListViewState extends State<ProxiesListView> {
  final _controller = ScrollController();
  final _headerStateNotifier = ValueNotifier<ProxiesListHeaderSelectorState>(
    const ProxiesListHeaderSelectorState(
      offset: 0,
      currentIndex: 0,
    ),
  );
  final List<double> _headerOffset = [];
  GroupNameProxiesMap _lastGroupNameProxiesMap = {};

  int _lastGroupsVersion = 0;
  List<String> _lastGroupNames = [];

  @override
  void initState() {
    super.initState();
    _controller.addListener(_adjustHeader);
  }

  void _adjustHeader() {
    final offset = _controller.offset;
    final index = _headerOffset.findInterval(offset);
    final currentIndex = index;
    var headerOffset = 0.0;
    if (index + 1 <= _headerOffset.length - 1) {
      final endOffset = _headerOffset[index + 1];
      final startOffset = endOffset - listHeaderHeight - 8;
      if (offset > startOffset && offset < endOffset) {
        headerOffset = offset - startOffset;
      }
    }
    _headerStateNotifier.value = _headerStateNotifier.value.copyWith(
      currentIndex: currentIndex,
      offset: max(headerOffset, 0),
    );
  }

  @override
  void dispose() {
    _headerStateNotifier.dispose();
    _controller
      ..removeListener(_adjustHeader)
      ..dispose();
    super.dispose();
  }

  List<Widget> _buildItems(
    WidgetRef ref, {
    required List<String> groupNames,
    required int columns,
    required ProxyCardType type,
    required String query,
  }) {
    final items = <Widget>[];
    final groupNameProxiesMap = <String, List<Proxy>>{};
    final groups = <Group>[];
    for (final groupName in groupNames) {
      final group = ref.watch(
        groupsProvider.select(
          (state) => state.getGroup(groupName),
        ),
      );
      if (group != null) groups.add(group);
    }

    for (var groupIndex = 0; groupIndex < groups.length; groupIndex++) {
      final group = groups[groupIndex];
      final groupName = group.name;
      final sortedProxies = globalState.appController.getSortProxies(
        group.all
            .where((item) => item.name.toLowerCase().contains(query))
            .toList(),
        group.testUrl,
      );
      groupNameProxiesMap[groupName] = sortedProxies;
      final chunks = sortedProxies.chunks(columns);
      final rows = chunks
          .map<Widget>((proxies) {
            final children = proxies
                .map<Widget>(
                  (proxy) => Flexible(
                    flex: 1,
                    child: RepaintBoundary(
                      child: ProxyCard(
                        testUrl: group.testUrl,
                        type: type,
                        groupType: group.type,
                        key: ValueKey('$groupName.${proxy.name}'),
                        proxy: proxy,
                        groupName: groupName,
                      ),
                    ),
                  ),
                )
                .fill(
                  columns,
                  filler: (_) => const Flexible(
                    child: SizedBox(),
                  ),
                )
                .separated(
                  const SizedBox(
                    width: 8,
                  ),
                );

            return Row(
              children: children.toList(),
            );
          })
          .separated(
            SizedBox(
              height: type == ProxyCardType.oneline ? 4 : 8,
            ),
          )
          .toList();
      items.add(
        ProxyGroupCard(
          key: ValueKey(groupName),
          group: group,
          proxies: rows,
          isFirst: groupIndex == 0,
          isLast: groupIndex == groups.length - 1,
        ),
      );
    }
    _lastGroupNameProxiesMap = groupNameProxiesMap;
    return items;
  }

  @override
  Widget build(BuildContext context) => Consumer(
        builder: (_, ref, __) {
          final state = ref.watch(proxiesListSelectorStateProvider);

          final groupsVersion = ref.watch(versionProvider);

          ref.watch(themeSettingProvider.select((state) => state.textScale));

          if (_lastGroupsVersion != groupsVersion ||
              !listEquals(_lastGroupNames, state.groupNames)) {
            _lastGroupsVersion = groupsVersion;
            _lastGroupNames = state.groupNames;

            _lastGroupNameProxiesMap.clear();

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {});
              }
            });
          }

          if (state.groupNames.isEmpty) {
            return NullStatus(
              label: appLocalizations.nullTip(appLocalizations.proxies),
            );
          }
          final items = _buildItems(
            ref,
            groupNames: state.groupNames,
            columns: state.columns,
            type: state.proxyCardType,
            query: state.query,
          );
          return RepaintBoundary(
            child: CommonScrollBar(
              controller: _controller,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ScrollConfiguration(
                      behavior: HiddenBarScrollBehavior(),
                      child: FocusTraversalGroup(
                        policy: WidgetOrderTraversalPolicy(),
                        child: ListView.builder(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            MediaQuery.paddingOf(context).bottom + 16,
                          ),
                          controller: _controller,
                          itemCount: items.length,
                          itemBuilder: (_, index) => items[index],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class ProxyGroupCard extends ConsumerStatefulWidget {
  const ProxyGroupCard({
    super.key,
    required this.group,
    required this.proxies,
    required this.isFirst,
    required this.isLast,
  });
  final Group group;
  final List<Widget> proxies;
  final bool isFirst;
  final bool isLast;

  @override
  ConsumerState<ProxyGroupCard> createState() => _ProxyGroupCardState();
}

class _ProxyGroupCardState extends ConsumerState<ProxyGroupCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _expansion;
  bool _isTesting = false;

  String get groupName => widget.group.name;

  @override
  void initState() {
    super.initState();
    _expansion = AnimationController(
        vsync: this,
        value: ref.read(unfoldSetProvider).contains(groupName) ? 1 : 0);
  }

  @override
  void dispose() {
    _expansion.dispose();
    super.dispose();
  }

  void _setExpanded(bool expand) {
    final groups = {...ref.read(unfoldSetProvider)};
    if (expand) {
      groups.add(groupName);
    } else {
      groups.remove(groupName);
    }
    globalState.appController.updateCurrentUnfoldSet(groups);
  }

  Future<void> _delayTest() async {
    if (_isTesting) return;
    if (!ref.read(unfoldSetProvider).contains(groupName)) _setExpanded(true);
    setState(() => _isTesting = true);
    try {
      await delayTest(widget.group.all, widget.group.testUrl);
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  Widget _buildIcon() => Consumer(
        builder: (_, ref, child) {
          final iconStyle = ref.watch(
            locationsStyleProvider.select(
              (state) => state.iconStyle,
            ),
          );
          final icon = ref.watch(locationsStyleProvider.select((state) {
            final iconMapEntryList = state.iconMap.entries.toList();
            final index = iconMapEntryList.indexWhere((item) {
              try {
                return RegExp(item.key).hasMatch(groupName);
              } catch (_) {
                return false;
              }
            });
            if (index != -1) {
              return iconMapEntryList[index].value;
            }
            return widget.group.icon;
          }));
          return switch (iconStyle) {
            ProxiesIconStyle.icon => Container(
                margin: const EdgeInsets.only(
                  right: 16,
                ),
                child: LayoutBuilder(
                  builder: (_, constraints) => CommonTargetIcon(
                    src: icon,
                    size: 38,
                  ),
                ),
              ),
            ProxiesIconStyle.none => Container(),
          };
        },
      );

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final expanded = unfoldSetProvider.select((set) => set.contains(groupName));
    final shouldExpand = ref.watch(expanded);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = fastEffectsDuration(context);
    ref.listen(expanded, (_, open) {
      final target = open ? 1.0 : 0.0;
      if (reduceMotion) {
        _expansion.value = target;
      } else {
        unawaited(_expansion.animateWith(SpringSimulation(
            defaultSpatialSpring, _expansion.value, target, _expansion.velocity,
            snapToEnd: true)));
      }
    });
    if (reduceMotion && _expansion.isAnimating) {
      _expansion.value = shouldExpand ? 1 : 0;
    }
    final corners = BorderRadius.only(
      topLeft: Radius.circular(widget.isFirst ? 24 : 6),
      topRight: Radius.circular(widget.isFirst ? 24 : 6),
      bottomLeft: Radius.circular(
        shouldExpand ? 6 : (widget.isLast ? 24 : 6),
      ),
      bottomRight: Radius.circular(
        shouldExpand ? 6 : (widget.isLast ? 24 : 6),
      ),
    );
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    final stackHeader =
        largeText && MediaQuery.sizeOf(context).width < maxMobileWidth;
    final title = EmojiText(
      groupName,
      maxLines: largeText ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: context.textTheme.titleMedium,
    );
    final selectedProxy = Consumer(
      builder: (_, ref, __) {
        final proxyName =
            ref.watch(getSelectedProxyNameProvider(groupName)).getSafeValue("");
        if (proxyName.isEmpty) {
          return const SizedBox.shrink();
        }
        final computed = widget.group.type.isComputedSelected;
        final pinned = computed &&
            (ref.watch(getProxyNameProvider(groupName))?.isNotEmpty ?? false);
        final status =
            pinned ? appLocalizations.proxyPinned : appLocalizations.auto;
        return EmojiText(
          overflow: TextOverflow.ellipsis,
          computed && !shouldExpand ? '$status · $proxyName' : proxyName,
          maxLines: stackHeader ? 2 : 1,
          style: context.textTheme.labelMedium?.toLight,
        );
      },
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        // Equal targets keep directional focus aligned across groups.
        Tooltip(
            message: _isTesting
                ? appLocalizations.testingProxyLatency
                : appLocalizations.testProxyLatency,
            excludeFromSemantics: true,
            child: MergeSemantics(
                child: Semantics(
                    label: appLocalizations.proxyGroupDelay(groupName),
                    child: IconButton(
                      onPressed: _isTesting ? null : _delayTest,
                      mouseCursor: WidgetStateMouseCursor.clickable,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 40,
                        height: 40,
                      ),
                      style: IconButton.styleFrom(
                        foregroundColor: colorScheme.onSurfaceVariant,
                      ),
                      icon: _isTesting
                          ? ExpressiveLoadingIndicator(
                              color: colorScheme.onSurface,
                              semanticsLabel:
                                  appLocalizations.testingProxyLatency,
                              placeholder: const Icon(Icons.speed_rounded),
                            )
                          : const Icon(Icons.speed_rounded),
                    )))),
        MergeSemantics(
            child: Semantics(
          expanded: shouldExpand,
          label: groupName,
          child: IconButton(
            style: IconButton.styleFrom(
              animationDuration: duration,
              backgroundColor: shouldExpand
                  ? colorScheme.secondaryContainer
                  : Colors.transparent,
              foregroundColor: shouldExpand
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
            mouseCursor: SystemMouseCursors.click,
            tooltip: shouldExpand
                ? appLocalizations.collapseProxyGroup
                : appLocalizations.expandProxyGroup,
            onPressed: () => _setExpanded(!shouldExpand),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(
              width: 40,
              height: 40,
            ),
            icon: RotationTransition(
              turns: Tween<double>(begin: 0, end: 0.5).animate(
                _expansion,
              ),
              child: const Icon(Icons.expand_more),
            ),
          ),
        )),
      ],
    );
    final labels = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [title, const SizedBox(height: 4), selectedProxy],
    );
    final header = Padding(
      padding: EdgeInsets.only(
        bottom: widget.isLast && !shouldExpand ? 0 : 2,
      ),
      child: Material(
        color: colorScheme.surfaceContainerLow.opacity80,
        shape: RoundedRectangleBorder(borderRadius: corners),
        animationDuration: duration,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          borderRadius: corners,
          hoverColor: colorScheme.onSurface.withValues(alpha: 0.08),
          onTap: () => _setExpanded(!shouldExpand),
          // The chevron exposes this action to keyboard and switch access.
          canRequestFocus: false,
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 10,
              horizontal: 16,
            ),
            child: stackHeader
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      labels,
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [_buildIcon(), actions],
                      ),
                    ],
                  )
                : Row(children: [
                    _buildIcon(),
                    Expanded(child: labels),
                    actions,
                  ]),
          ),
        ),
      ),
    );

    // Keep the action targets stable while the body opens. A clipped group
    // must also leave focus traversal and the accessibility tree.
    return Column(children: [
      header,
      AnimatedBuilder(
        animation: _expansion,
        builder: (context, child) => _expansion.value == 0 && !shouldExpand
            ? const SizedBox.shrink()
            : ClipRect(
                child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: _expansion.value,
                    child: child)),
        child: ExcludeSemantics(
          excluding: !shouldExpand,
          child: ExcludeFocus(
            excluding: !shouldExpand,
            child: AnimatedOpacity(
              duration: duration,
              curve: fastEffectsCurve,
              opacity: shouldExpand ? 1 : 0,
              child: Container(
                margin: EdgeInsets.only(bottom: widget.isLast ? 0 : 2),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow.opacity80,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(6),
                    topRight: const Radius.circular(6),
                    bottomLeft: Radius.circular(widget.isLast ? 24 : 6),
                    bottomRight: Radius.circular(widget.isLast ? 24 : 6),
                  ),
                ),
                child: Column(children: widget.proxies),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}
