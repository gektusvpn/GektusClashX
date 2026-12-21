import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/zashboard.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/widgets.dart';

import 'item.dart';
import 'requests.dart';

enum _ConnTab { active, log }

class ConnectionsView extends ConsumerStatefulWidget {
  const ConnectionsView({super.key});

  @override
  ConsumerState<ConnectionsView> createState() => _ConnectionsViewState();
}

class _ConnectionsViewState extends ConsumerState<ConnectionsView>
    with PageMixin {
  _ConnTab _tab = _ConnTab.active;
  final _active = GlobalKey<_ActiveConnectionsBodyState>();
  String _query = '';
  List<String> _keywords = const [];

  Future<void> _closeAll() async {
    final strings = appLocalizations;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(strings.closeAllConnections),
        content: Text(strings.connectionCloseWarning),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.connectionCloseConfirm)),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      if (await clashCore.closeConnections()) return;
    } catch (_) {
      // IPC failures and a negative reply have the same recovery.
    } finally {
      _active.currentState?._syncPolling();
    }
    if (mounted) globalState.showNotifier(strings.connectionsCloseFailed);
  }

  @override
  List<Widget> get actions => [
        if (_tab == _ConnTab.log)
          const _ZashboardButton()
        else
          CommonPopupBox(
            targetBuilder: (open, focus, states) => IconButton(
              tooltip: appLocalizations.more,
              focusNode: focus,
              statesController: states,
              onPressed: open,
              icon: const Icon(Icons.more_vert),
            ),
            popup: CommonPopupMenu(
              separateLastItem: true,
              items: [
                PopupMenuItemData(
                  label: 'zashboard',
                  icon: Icons.dashboard_outlined,
                  onPressed: () => openZashboard(context,
                      inApp: ref.read(appSettingProvider).zashboardInApp),
                ),
                PopupMenuItemData(
                  label: appLocalizations.closeAllConnections,
                  icon: Icons.link_off_rounded,
                  onPressed: _closeAll,
                ),
              ],
            ),
          ),
      ];

  @override
  Null Function(String value) get onSearch => (value) {
        setState(() {
          _query = value;
        });
      };

  @override
  Null Function(List<String> keywords) get onKeywordsUpdate => (keywords) {
        setState(() {
          _keywords = keywords;
        });
      };

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      isCurrentPageProvider(
        PageLabel.connections,
        handler: (pageLabel, _) =>
            pageLabel == PageLabel.tools &&
            !(ref.read(isAndroidTVProvider).valueOrNull ?? false),
      ),
      (prev, next) {
        if (prev != next && next) {
          initPageState();
        }
      },
      fireImmediately: true,
    );
  }

  void _selectTab(_ConnTab tab) {
    if (_tab == tab) return;
    setState(() => _tab = tab);
    context.commonScaffoldState?.actions = actions;
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: _ConnTab.values.length,
        animationDuration:
            MediaQuery.disableAnimationsOf(context) ? Duration.zero : null,
        child: Column(children: [
          TabBar(
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            onTap: (index) => _selectTab(_ConnTab.values[index]),
            tabs: [
              Tab(text: appLocalizations.connectionsActive),
              Tab(text: appLocalizations.connectionsLog),
            ],
          ),
          Expanded(
            child: IndexedStack(
              index: _tab.index,
              children: [
                ActiveConnectionsBody(
                  key: _active,
                  query: _query,
                  keywords: _keywords,
                  active: _tab == _ConnTab.active,
                ),
                LogConnectionsBody(query: _query, keywords: _keywords),
              ],
            ),
          ),
        ]),
      );
}

/// Opens zashboard pointed at this client's external-controller — in the
/// built-in webview or the external browser, per the zashboardInApp setting.
/// URL building lives in [buildZashboardUrl].
class _ZashboardButton extends ConsumerWidget {
  const _ZashboardButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inApp = ref.watch(
      appSettingProvider.select((state) => state.zashboardInApp),
    );
    return IconButton(
      tooltip: 'zashboard',
      onPressed: () => openZashboard(context, inApp: inApp),
      icon: SvgPicture.asset(
        'assets/images/icons/zashboard.svg',
        width: 20,
        height: 20,
        // Match the other app-bar icons (muted) rather than render pure white.
        colorFilter: ColorFilter.mode(
          context.colorScheme.onSurfaceVariant,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}

/// The "Active" tab body: a 2s snapshot poll of live connections (gated on the page
/// being current AND this tab selected), with per-row block. Plain body — the parent
/// owns the app-bar; search/keywords arrive as [query]/[keywords].
class ActiveConnectionsBody extends ConsumerStatefulWidget {
  const ActiveConnectionsBody({
    super.key,
    required this.query,
    required this.keywords,
    required this.active,
  });

  final String query;
  final List<String> keywords;
  final bool active;

  @override
  ConsumerState<ActiveConnectionsBody> createState() =>
      _ActiveConnectionsBodyState();
}

class _ActiveConnectionsBodyState extends ConsumerState<ActiveConnectionsBody>
    with WidgetsBindingObserver {
  final _connectionsStateNotifier = ValueNotifier<ConnectionsState>(
    const ConnectionsState(loading: true),
  );
  final ScrollController _scrollController = ScrollController(
    keepScrollOffset: false,
  );

  Timer? timer;
  bool _isPageVisible = false;
  bool _foreground = true;
  bool _failed = false;
  int _generation = 0;

  bool get _shouldPoll => widget.active && _isPageVisible && _foreground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectionsStateNotifier.value = _connectionsStateNotifier.value.copyWith(
      query: widget.query,
      keywords: widget.keywords,
    );
    ref.listenManual(
      isCurrentPageProvider(
        PageLabel.connections,
        handler: (pageLabel, _) =>
            pageLabel == PageLabel.tools &&
            !(ref.read(isAndroidTVProvider).valueOrNull ?? false),
      ),
      (prev, next) {
        _isPageVisible = next;
        _syncPolling();
      },
      fireImmediately: true,
    );
  }

  @override
  void didUpdateWidget(ActiveConnectionsBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query ||
        !listEquals(oldWidget.keywords, widget.keywords)) {
      _connectionsStateNotifier.value =
          _connectionsStateNotifier.value.copyWith(
        query: widget.query,
        keywords: widget.keywords,
      );
    }
    if (oldWidget.active != widget.active) {
      _syncPolling();
    }
  }

  void _syncPolling() {
    timer?.cancel();
    final generation = ++_generation;
    if (_shouldPoll) unawaited(_updateConnections(generation));
  }

  Future<void> _updateConnections(int generation) async {
    List<Connection>? result;
    try {
      result = await clashCore.getConnections();
    } catch (_) {
      // The core may be restarting. Keep polling while the tab is visible.
    }
    if (!mounted || generation != _generation || !_shouldPoll) return;
    if (_failed != (result == null)) setState(() => _failed = result == null);
    _connectionsStateNotifier.value = _connectionsStateNotifier.value.copyWith(
      connections: result ?? const [],
      loading: false,
    );
    timer =
        Timer(const Duration(seconds: 2), () => _updateConnections(generation));
  }

  Future<void> _handleBlockConnection(String id) async {
    var closed = false;
    try {
      closed = await clashCore.closeConnection(id);
    } catch (_) {
      // Refresh after a lost response too.
    }
    if (!mounted) return;
    if (!closed) {
      globalState.showNotifier(appLocalizations.connectionCloseFailed);
    }
    _syncPolling();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncPolling();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    _connectionsStateNotifier.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<ConnectionsState>(
        valueListenable: _connectionsStateNotifier,
        builder: (context, state, _) {
          if (state.loading) {
            return Center(
                child: ExpressiveLoadingIndicator.page(context,
                    semanticsLabel: appLocalizations.connectionsActive));
          }
          if (_failed) {
            return NullStatus(label: appLocalizations.connectionsLoadFailed);
          }
          return ConnectionList(
            controller: _scrollController,
            state: state,
            mode: ConnectionRowMode.active,
            onBlock: _handleBlockConnection,
          );
        },
      );
}
