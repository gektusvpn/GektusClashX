import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/list.dart';
import 'package:gektusclashx/views/proxies/providers.dart';
import 'package:gektusclashx/widgets/widgets.dart';

import 'common.dart';
import 'setting.dart';
import 'tab.dart';

class ProxiesView extends ConsumerStatefulWidget {
  const ProxiesView({super.key});

  @override
  ConsumerState<ProxiesView> createState() => _ProxiesViewState();
}

class _ProxiesViewState extends ConsumerState<ProxiesView> with PageMixin {
  bool _hasProviders = false;
  bool _isTab = false;
  bool _isTestingAll = false;

  Future<void> _pingAllGroups() async {
    if (_isTestingAll) return;
    setState(() => _isTestingAll = true);
    try {
      final groups = ref.read(currentGroupsStateProvider).value;
      if (groups.isEmpty) {
        await clashCore.healthCheck();
        return;
      }
      globalState.appController.updateCurrentUnfoldSet({
        ...ref.read(unfoldSetProvider),
        ...groups.map((group) => group.name),
      });
      await checkAllGroups(groups);
    } finally {
      if (mounted) setState(() => _isTestingAll = false);
    }
  }

  @override
  List<Widget> get actions => [
        Consumer(
          builder: (_, ref, child) {
            final globalModeEnabled = ref.watch(globalModeEnabledProvider);
            if (!globalModeEnabled) return const SizedBox.shrink();
            return child!;
          },
          child: const _ModeSelectorAction(),
        ),
        if (!_isTab) ...[
          Consumer(
            builder: (_, ref, __) {
              final unfoldSet = ref.watch(unfoldSetProvider);
              final groupNames = ref.watch(
                currentGroupsStateProvider.select(
                  (state) => state.value.map((e) => e.name).toList(),
                ),
              );
              final allExpanded =
                  groupNames.isNotEmpty && groupNames.every(unfoldSet.contains);
              return CommonHeaderIconButton(
                mouseCursor: SystemMouseCursors.click,
                tooltip: allExpanded
                    ? appLocalizations.collapseAll
                    : appLocalizations.expandAll,
                onPressed: () {
                  if (allExpanded) {
                    globalState.appController.updateCurrentUnfoldSet({});
                  } else {
                    globalState.appController
                        .updateCurrentUnfoldSet(groupNames.toSet());
                  }
                },
                icon: Icon(
                  allExpanded ? Icons.unfold_less : Icons.unfold_more,
                ),
              );
            },
          ),
        ],
        CommonPopupBox(
          targetBuilder: (open, focusNode, statesController) =>
              CommonHeaderIconButton(
            mouseCursor: SystemMouseCursors.click,
            focusNode: focusNode,
            statesController: statesController,
            onPressed: open,
            icon: const Icon(
              Icons.more_vert,
            ),
          ),
          popup: CommonPopupMenu(
            mouseCursor: WidgetStateMouseCursor.clickable,
            items: [
              PopupMenuItemData(
                icon: Icons.speed_rounded,
                label: appLocalizations.testAllDelay,
                onPressed: () => unawaited(_pingAllGroups()),
              ),
              PopupMenuItemData(
                icon: Icons.tune,
                label: appLocalizations.settings,
                onPressed: () => unawaited(
                  showSheet(
                    context: context,
                    props: const SheetProps(
                      isScrollControlled: true,
                    ),
                    builder: (_, type) => AdaptiveSheetScaffold(
                      type: type,
                      body: const ProxiesSetting(),
                      title: appLocalizations.settings,
                    ),
                  ),
                ),
              ),
              if (_hasProviders)
                PopupMenuItemData(
                  icon: Icons.poll_outlined,
                  label: appLocalizations.providers,
                  onPressed: () => unawaited(
                    showExtend(
                      context,
                      builder: (_, type) => const ProvidersView(),
                    ),
                  ),
                ),
            ],
          ),
        )
      ];

  @override
  void initState() {
    ref.listenManual(
      proxiesActionsStateProvider,
      fireImmediately: true,
      (prev, next) {
        if (prev == next) {
          return;
        }
        if (next.pageLabel == PageLabel.proxies) {
          _hasProviders = next.hasProviders;
          _isTab = next.type == ProxiesType.tab;
          initPageState();
          return;
        }
      },
    );
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    if (isAndroidTV) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    appLocalizations.locations,
                    style: context.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TVDrawerEdge(
                  child: TVFocusEffect(
                    enabled: true,
                    borderRadius: BorderRadius.circular(24),
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              context.colorScheme.surfaceContainerHigh,
                          foregroundColor: context.colorScheme.onSurfaceVariant,
                        ),
                        onPressed: _isTestingAll ? null : _pingAllGroups,
                        icon: const Icon(Icons.speed_rounded),
                        label: Text(appLocalizations.testAllDelay),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isTestingAll) _buildLatencyProgress(),
          const Expanded(child: ProxiesTabView(isAndroidTV: true)),
        ],
      );
    }
    final proxiesType = ref.watch(
      locationsStyleProvider.select(
        (state) => state.type,
      ),
    );
    final content = switch (proxiesType) {
      ProxiesType.tab => const ProxiesTabView(),
      ProxiesType.list => const ProxiesListView(),
    };
    return Column(
      children: [
        if (_isTestingAll) _buildLatencyProgress(),
        Expanded(child: content),
      ],
    );
  }

  Widget _buildLatencyProgress() => LinearProgressIndicator(
        semanticsLabel: appLocalizations.testingProxyLatency,
      );
}

class _ModeSelectorAction extends ConsumerWidget {
  const _ModeSelectorAction();

  String _modeLabel(BuildContext context, Mode mode) => switch (mode) {
        Mode.rule => appLocalizations.rule,
        Mode.global => appLocalizations.global,
        Mode.direct => appLocalizations.direct,
      };

  IconData _modeIcon(Mode mode) => switch (mode) {
        Mode.rule => Icons.rule,
        Mode.global => Icons.public,
        Mode.direct => Icons.flash_on,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );

    return CommonPopupBox(
      targetBuilder: (open, focusNode, statesController) =>
          CommonHeaderIconButton(
        mouseCursor: SystemMouseCursors.click,
        focusNode: focusNode,
        statesController: statesController,
        tooltip: appLocalizations.action_mode,
        onPressed: open,
        icon: Icon(_modeIcon(mode)),
      ),
      popup: CommonPopupMenu(
        mouseCursor: WidgetStateMouseCursor.clickable,
        items: [
          for (final item in Mode.values.where((m) => m != Mode.direct))
            PopupMenuItemData(
              icon: _modeIcon(item),
              label: _modeLabel(context, item),
              selected: item == mode,
              onPressed: () {
                globalState.appController.changeMode(item);
              },
            ),
        ],
      ),
    );
  }
}
