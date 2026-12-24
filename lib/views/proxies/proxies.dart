import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/list.dart';
import 'package:gektusclashx/views/proxies/providers.dart';
import 'package:gektusclashx/widgets/progress_theme.dart';
import 'package:gektusclashx/widgets/widgets.dart';

import 'common.dart';
import 'setting.dart';
import 'tab.dart';

class ProxiesView extends ConsumerStatefulWidget {
  const ProxiesView({super.key, this.onOpenMainWindow});

  final VoidCallback? onOpenMainWindow;

  @override
  ConsumerState<ProxiesView> createState() => _ProxiesViewState();
}

class _ProxiesViewState extends ConsumerState<ProxiesView> with PageMixin {
  bool _hasProviders = false;
  bool _isTab = false;
  bool _isTestingGroups = false;

  Future<void> _pingGroups({bool currentOnly = false}) async {
    if (_isTestingGroups) return;
    setState(() => _isTestingGroups = true);
    try {
      final groups = ref.read(currentGroupsStateProvider).value;
      if (currentOnly) {
        final name = ref.read(proxiesSelectorStateProvider).currentGroupName;
        final group = name == null ? null : groups.getGroup(name);
        if (group != null) await delayTest(group.all, group.testUrl);
        return;
      }
      if (groups.isEmpty) {
        await clashCore.healthCheck();
        return;
      }
      await checkAllGroups(groups);
    } finally {
      if (mounted) setState(() => _isTestingGroups = false);
    }
  }

  Future<void> _chooseMode() async {
    final mode = ref.read(patchClashConfigProvider).mode;
    final profileId = ref.read(currentProfileIdProvider);
    final selected = await showDialog<Mode>(
      context: context,
      builder: (_) => OptionsDialog<Mode>(
        title: appLocalizations.mode,
        value: mode,
        options: const [Mode.rule, Mode.global],
        textBuilder: (option) => option == Mode.rule
            ? appLocalizations.rule
            : appLocalizations.global,
        subtitleBuilder: (option) => Text(option == Mode.rule
            ? appLocalizations.ruleModeDescription
            : appLocalizations.globalModeDescription),
      ),
    );
    if (!mounted ||
        selected == null ||
        selected == mode ||
        ref.read(currentProfileIdProvider) != profileId ||
        ref.read(patchClashConfigProvider).mode != mode) {
      return;
    }
    await globalState.appController.changeMode(selected);
  }

  Widget _activeMode(BuildContext context, WidgetRef ref, Widget? child) {
    final mode =
        ref.watch(patchClashConfigProvider.select((state) => state.mode));
    if (mode == Mode.rule || !ref.watch(globalModeEnabledProvider)) {
      return const SizedBox.shrink();
    }
    final label =
        mode == Mode.global ? appLocalizations.global : appLocalizations.direct;
    final icon = Icon(mode == Mode.global ? Icons.public : Icons.flash_on);
    if (MediaQuery.sizeOf(context).width >= maxLaptopWidth &&
        MediaQuery.textScalerOf(context).scale(14) <= 20) {
      return FilledButton.tonalIcon(
        style: FilledButton.styleFrom(visualDensity: VisualDensity.standard),
        onPressed: _chooseMode,
        icon: icon,
        label: Text(label),
      );
    }
    return CommonHeaderIconButton(
      mouseCursor: SystemMouseCursors.click,
      tooltip: '${appLocalizations.action_mode} ($label)',
      onPressed: _chooseMode,
      icon: icon,
    );
  }

  @override
  List<Widget> get actions => [
        Consumer(builder: _activeMode),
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
        Consumer(builder: _moreActions),
        if (widget.onOpenMainWindow != null)
          CommonHeaderIconButton(
            tooltip: appLocalizations.openMainWindow,
            mouseCursor: SystemMouseCursors.click,
            onPressed: widget.onOpenMainWindow,
            icon: const Icon(Icons.open_in_full_rounded),
          ),
      ];

  Widget _moreActions(BuildContext context, WidgetRef ref, Widget? child) =>
      CommonPopupBox(
        targetBuilder: (open, focusNode, statesController) =>
            CommonHeaderIconButton(
          mouseCursor: SystemMouseCursors.click,
          focusNode: focusNode,
          statesController: statesController,
          tooltip: appLocalizations.locationActions,
          onPressed: open,
          icon: const Icon(
            Icons.more_vert,
          ),
        ),
        popup: CommonPopupMenu(
          separateLastItem: true,
          mouseCursor: WidgetStateMouseCursor.clickable,
          items: [
            if (_isTab)
              PopupMenuItemData(
                icon: Icons.speed_rounded,
                label: appLocalizations.testCurrentGroup,
                onPressed: () => unawaited(_pingGroups(currentOnly: true)),
              ),
            PopupMenuItemData(
              icon: Icons.network_check_rounded,
              label: appLocalizations.testAllDelay,
              onPressed: () => unawaited(_pingGroups()),
            ),
            if (ref.watch(globalModeEnabledProvider))
              PopupMenuItemData(
                icon: Icons.alt_route_rounded,
                label: appLocalizations.action_mode,
                onPressed: _chooseMode,
              ),
            if (_hasProviders)
              PopupMenuItemData(
                icon: Icons.poll_outlined,
                label: appLocalizations.providers,
                onPressed: () => unawaited(
                  showExtend(
                    context,
                    props: const ExtendProps(maxWidth: 400),
                    builder: (_, type) => ProvidersView(type: type),
                  ),
                ),
              ),
            PopupMenuItemData(
              icon: Icons.tune,
              label: appLocalizations.settings,
              onPressed: () => unawaited(showExtend(
                context,
                props: const ExtendProps(maxWidth: 400),
                builder: (_, type) => AdaptiveSheetScaffold(
                  type: type,
                  body: const ProxiesSetting(),
                  title: appLocalizations.settings,
                ),
              )),
            ),
          ],
        ),
      );

  @override
  void initState() {
    ref.listenManual(
      proxiesActionsStateProvider,
      fireImmediately: true,
      (prev, next) {
        if (prev == next) {
          return;
        }
        if (widget.onOpenMainWindow != null ||
            next.pageLabel == PageLabel.proxies) {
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
                  child: Focus(
                    canRequestFocus: false,
                    onKeyEvent: (_, event) {
                      if (event is KeyDownEvent &&
                          event.logicalKey == LogicalKeyboardKey.arrowDown &&
                          focusTVPageContent(restore: false)) {
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: TVFocusEffect(
                      enabled: true,
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                context.colorScheme.surfaceContainerHigh,
                            foregroundColor:
                                context.colorScheme.onSurfaceVariant,
                          ),
                          onPressed: _isTestingGroups ? null : _pingGroups,
                          icon: const Icon(Icons.speed_rounded),
                          label: Text(appLocalizations.testAllDelay),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
              child: _withLatencyProgress(
                  const ProxiesTabView(isAndroidTV: true))),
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
    return _withLatencyProgress(content);
  }

  Widget _withLatencyProgress(Widget content) => RefreshProgressOverlay(
        active: _isTestingGroups,
        semanticsLabel: appLocalizations.testingProxyLatency,
        child: content,
      );
}
