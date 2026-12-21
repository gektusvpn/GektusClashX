import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';

import 'item.dart';

/// The "Log" tab body: the newest-first stream of requests fed by
/// requestsProvider. A plain body (no PageMixin) — the merged ConnectionsView owns
/// the app-bar; search/keywords are passed down as [query]/[keywords].
class LogConnectionsBody extends ConsumerStatefulWidget {
  const LogConnectionsBody({
    super.key,
    this.query = '',
    this.keywords = const [],
  });

  final String query;
  final List<String> keywords;

  @override
  ConsumerState<LogConnectionsBody> createState() => _LogConnectionsBodyState();
}

class _LogConnectionsBodyState extends ConsumerState<LogConnectionsBody> {
  late final ValueNotifier<ConnectionsState> _requestsStateNotifier;
  List<Connection> _requests = [];
  final _scrollController = ScrollController();
  Timer? _batch;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_publishRequests);
    _requests = globalState.appState.requests.list;
    _requestsStateNotifier = ValueNotifier<ConnectionsState>(
      ConnectionsState(
        connections: _requests,
        query: widget.query,
        keywords: widget.keywords,
      ),
    );
    ref.listenManual(
      requestsProvider.select((state) => state.list),
      (prev, next) {
        if (!connectionListEquality.equals(prev, next)) {
          _requests = next;
          if (next.isEmpty) {
            _requestsStateNotifier.value =
                _requestsStateNotifier.value.copyWith(connections: next);
            return;
          }
          _batch ??= Timer(commonDuration, () {
            _batch = null;
            _publishRequests();
          });
        }
      },
    );
  }

  @override
  void didUpdateWidget(LogConnectionsBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query ||
        !listEquals(oldWidget.keywords, widget.keywords)) {
      _requestsStateNotifier.value = _requestsStateNotifier.value.copyWith(
        connections: _requests,
        query: widget.query,
        keywords: widget.keywords,
      );
    }
  }

  @override
  void dispose() {
    _batch?.cancel();
    _requestsStateNotifier.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Don't move a row under the pointer while the user reads older entries.
  void _publishRequests() {
    if (_scrollController.hasClients && _scrollController.offset > 0) return;
    _requestsStateNotifier.value = _requestsStateNotifier.value.copyWith(
      connections: _requests,
    );
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<ConnectionsState>(
        valueListenable: _requestsStateNotifier,
        builder: (_, state, __) => ConnectionList(
          controller: _scrollController,
          state: state,
          mode: ConnectionRowMode.log,
        ),
      );
}
