import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:gektusclashx/state.dart';

class CommonPopScope extends StatefulWidget {
  const CommonPopScope({
    super.key,
    required this.child,
    this.onPop,
    this.canPop,
  });

  /// Decide ahead of the gesture when no confirmation or local back action
  /// is needed. Omitted values retain interception for existing callbacks.
  final bool? canPop;
  final Widget child;
  final FutureOr<bool> Function()? onPop;

  @override
  State<CommonPopScope> createState() => _CommonPopScopeState();
}

class _CommonPopScopeState extends State<CommonPopScope> {
  bool _pending = false;

  Future<void> _handleBlockedPop(bool didPop, Object? result) async {
    final onPop = widget.onPop;
    if (didPop || _pending || onPop == null || (widget.canPop ?? false)) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    _pending = true;
    try {
      final allowed = await onPop();
      // A confirmation can outlive its page or open a different route.
      if (allowed && mounted && route.isCurrent) {
        Navigator.of(context).pop(result);
      }
    } finally {
      _pending = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: widget.canPop ?? widget.onPop == null,
        onPopInvokedWithResult: _handleBlockedPop,
        child: widget.child,
      );
}

class SystemBackBlock extends StatefulWidget {
  const SystemBackBlock({
    super.key,
    required this.child,
  });
  final Widget child;

  @override
  State<SystemBackBlock> createState() => _SystemBackBlockState();
}

class _SystemBackBlockState extends State<SystemBackBlock> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      globalState.appController.backBlock();
    });
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      globalState.appController.unBackBlock();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
