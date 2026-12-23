import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/views/profiles/tv_profile_switcher.dart';

import 'effect.dart';
import 'profile_avatar.dart';
import 'tv_controls.dart';

typedef TVNavigationLabelBuilder = String Function(PageLabel label);

FocusNode? _activeTVDestinationFocusNode;
bool _tvNavigationDrawerHasFocus = false;
FocusScopeNode? _activeTVContentScope;

/// Identifies the initial D-pad destination when reading order would pick
/// a secondary action (e.g. the "test all" button above the group tabs).
class TVPageEntry extends StatelessWidget {
  const TVPageEntry({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

bool focusTVPageContent({bool restore = true}) {
  final scope = _activeTVContentScope;
  if (scope == null) return false;
  final remembered = scope.focusedChild;
  if (restore && remembered != null && remembered.canRequestFocus) {
    remembered.requestFocus();
    return true;
  }
  for (final node in scope.traversalDescendants) {
    if (node.context?.findAncestorWidgetOfExactType<TVPageEntry>()?.active ??
        false) {
      node.requestFocus();
      return true;
    }
  }
  final target = ReadingOrderTraversalPolicy()
      .findFirstFocus(scope, ignoreCurrentFocus: true);
  if (target == null || target == scope) return false;
  target.requestFocus();
  return true;
}

/// Keeps each TV destination's focus history independent of the drawer.
class TVPageFocus extends StatefulWidget {
  const TVPageFocus({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<TVPageFocus> createState() => _TVPageFocusState();
}

class _TVPageFocusState extends State<TVPageFocus> {
  final _scope = FocusScopeNode(debugLabel: 'TV destination content');

  @override
  void dispose() {
    if (_activeTVContentScope == _scope) _activeTVContentScope = null;
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.active) _activeTVContentScope = _scope;
    return ExcludeFocus(
      excluding: !widget.active,
      child: FocusScope(node: _scope, child: widget.child),
    );
  }
}

bool get isTVNavigationDrawerFocused => _tvNavigationDrawerHasFocus;

/// Moves focus from page content to the active destination in the TV drawer.
/// Returns false when focus is already inside the drawer.
bool focusTVNavigationDrawer() {
  if (_tvNavigationDrawerHasFocus) return false;
  final node = _activeTVDestinationFocusNode;
  if (node == null || !node.canRequestFocus) return false;
  node.requestFocus();
  return true;
}

/// The left edge of a content row leads back to the active drawer item.
class TVDrawerEdge extends StatelessWidget {
  const TVDrawerEdge({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) {
          if ((event is KeyDownEvent || event is KeyRepeatEvent) &&
              event.logicalKey == LogicalKeyboardKey.arrowLeft &&
              focusTVNavigationDrawer()) {
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: child,
      );
}

/// Persistent TV navigation. Moving focus previews a destination, while
/// Select and Right enter it. The connection control belongs to the rail.
class TVNavigationDrawer extends ConsumerStatefulWidget {
  const TVNavigationDrawer({
    super.key,
    required this.navigationItems,
    required this.currentIndex,
    required this.labelBuilder,
    required this.onSelected,
    this.connection,
  });

  final List<NavigationItem> navigationItems;
  final int currentIndex;
  final TVNavigationLabelBuilder labelBuilder;
  final ValueChanged<PageLabel> onSelected;
  final Widget? connection;

  @override
  ConsumerState<TVNavigationDrawer> createState() => _TVNavigationDrawerState();
}

class _TVNavigationDrawerState extends ConsumerState<TVNavigationDrawer> {
  final _connectionSlot = FocusNode(debugLabel: 'TV connection slot');
  PageLabel? _entering;
  final _profileFocusNode = FocusNode(debugLabel: 'TV switch profile');
  final _destinationFocusNodes = <PageLabel, FocusNode>{};

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_restoreLostFocus);
  }

  // Flutter drops focus back to the route when a focused control is removed,
  // e.g. after disconnecting with expired or exhausted traffic.
  void _restoreLostFocus() {
    if (FocusManager.instance.primaryFocus is! FocusScopeNode) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          FocusScope.of(context).hasPrimaryFocus &&
          (ModalRoute.isCurrentOf(context) ?? false)) {
        (_connectionSlot.traversalDescendants.firstOrNull ??
                _destinationFocusNodes[_current])
            ?.requestFocus();
      }
    });
  }

  void _syncDestinationFocusNodes(List<NavigationItem> items) {
    final labels = items.map((item) => item.label).toSet();
    final removedLabels = _destinationFocusNodes.keys.toSet()
      ..removeAll(labels);
    for (final label in removedLabels) {
      final removed = _destinationFocusNodes.remove(label);
      if (removed != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
      }
    }
    for (final item in items) {
      _destinationFocusNodes.putIfAbsent(
        item.label,
        () => FocusNode(debugLabel: 'TV drawer: ${item.label.name}'),
      );
    }
  }

  PageLabel get _current => widget.navigationItems[widget.currentIndex].label;

  void _enter(PageLabel label) {
    if (_current == label) {
      focusTVPageContent();
      return;
    }
    _entering = label;
    widget.onSelected(label);
  }

  @override
  void didUpdateWidget(covariant TVNavigationDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationItems[oldWidget.currentIndex].label == _current) {
      return;
    }
    final enterContent = _entering == _current;
    _entering = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_tvNavigationDrawerHasFocus) return;
      if (enterContent && focusTVPageContent()) return;
      _activeTVDestinationFocusNode?.requestFocus();
    });
  }

  @override
  void dispose() {
    if (_destinationFocusNodes.values.contains(_activeTVDestinationFocusNode)) {
      _activeTVDestinationFocusNode = null;
      _tvNavigationDrawerHasFocus = false;
    }
    FocusManager.instance.removeListener(_restoreLostFocus);
    _connectionSlot.dispose();
    _profileFocusNode.dispose();
    for (final node in _destinationFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight) {
      final target = _destinationFocusNodes.entries
          .where((entry) => entry.value.hasFocus)
          .firstOrNull;
      _enter(target?.key ?? _current);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) return KeyEventResult.handled;
    if (key != LogicalKeyboardKey.arrowUp &&
        key != LogicalKeyboardKey.arrowDown) {
      return KeyEventResult.ignored;
    }
    final nodes = [
      _profileFocusNode,
      for (final item in widget.navigationItems)
        _destinationFocusNodes[item.label]!,
      ..._connectionSlot.traversalDescendants,
    ];
    final index = nodes.indexWhere((node) => node.hasFocus);
    final next = index + (key == LogicalKeyboardKey.arrowUp ? -1 : 1);
    if (index >= 0 && next >= 0 && next < nodes.length) {
      nodes[next].requestFocus();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    _syncDestinationFocusNodes(widget.navigationItems);
    _activeTVDestinationFocusNode = _destinationFocusNodes[_current];
    final profile = ref.watch(currentProfileProvider);
    final width = MediaQuery.sizeOf(context).width;
    final inset = (width * 0.05).clamp(0.0, 48.0) + 6;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _handleKey,
      onFocusChange: (focused) => _tvNavigationDrawerHasFocus = focused,
      child: ColoredBox(
        color: context.colorScheme.surfaceContainer,
        child: SizedBox(
          width: (width * 0.36).clamp(180.0, 244.0),
          child: SafeArea(
            right: false,
            minimum: EdgeInsetsDirectional.fromSTEB(inset, 34, 16, 34)
                .resolve(Directionality.of(context)),
            child: LayoutBuilder(builder: (context, constraints) {
              final compact = constraints.maxHeight < 346;
              final items = Column(mainAxisSize: MainAxisSize.min, children: [
                for (final (i, item) in widget.navigationItems.indexed) ...[
                  if (i != 0) SizedBox(height: compact ? 6 : 12),
                  _RailButton(
                    focusNode: _destinationFocusNodes[item.label]!,
                    label: widget.labelBuilder(item.label),
                    selected: item.label == _current,
                    onPressed: () => _enter(item.label),
                    icon: item.icon,
                  ),
                ],
              ]);
              final profileButton = _RailButton(
                focusNode: _profileFocusNode,
                label:
                    profile?.label ?? profile?.id ?? appLocalizations.profile,
                hint: appLocalizations.switchProfile,
                icon: ProfileAvatar(profile: profile, size: 36),
                onPressed: () async {
                  await showTVProfileSwitcher(context);
                  if (mounted) _profileFocusNode.requestFocus();
                },
              );
              final connection = Focus(
                focusNode: _connectionSlot,
                canRequestFocus: false,
                child: widget.connection ?? const SizedBox.shrink(),
              );
              if (compact) {
                return SingleChildScrollView(
                  child: Column(children: [
                    profileButton,
                    const SizedBox(height: 12),
                    items,
                    connection
                  ]),
                );
              }
              return Column(children: [
                profileButton,
                const SizedBox(height: 32),
                Expanded(child: Center(child: items)),
                SizedBox(height: 88, child: connection),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.focusNode,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.hint,
    this.selected = false,
  });

  final FocusNode focusNode;
  final String label;
  final Widget icon;
  final VoidCallback onPressed;
  final String? hint;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
        hint: hint,
        selected: hint == null ? selected : null,
        child: TVFocusEffect(
          enabled: true,
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 48,
            width: double.infinity,
            child: TextButton(
              focusNode: focusNode,
              onPressed: onPressed,
              style: tvButtonStyle(context,
                      selected: selected, transparent: hint == null)
                  .copyWith(
                      padding: const WidgetStatePropertyAll(EdgeInsets.zero)),
              child: Row(children: [
                SizedBox(
                    width: 48,
                    child: Center(
                        child: IconTheme.merge(
                            data: const IconThemeData(size: 24), child: icon))),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600))),
                const SizedBox(width: 10),
              ]),
            ),
          ),
        ),
      );
}
