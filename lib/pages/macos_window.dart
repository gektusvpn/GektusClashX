import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';
import 'package:gektusclashx/views/proxies/proxies.dart';
import 'package:gektusclashx/widgets/widgets.dart';

/// AppKit lends the main Flutter view to the popover. Keep the main navigator
/// and its routes alive so a temporary location change never changes its tab.
class MacOSWindowHost extends ConsumerStatefulWidget {
  const MacOSWindowHost({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  ConsumerState<MacOSWindowHost> createState() => _MacOSWindowHostState();
}

class _MacOSWindowHostState extends ConsumerState<MacOSWindowHost> {
  final _boundary = GlobalKey();
  Route<void>? _panel;

  @override
  void initState() {
    super.initState();
    StatusBarManager.windowChannel.setMethodCallHandler(_onWindowEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final silent = ref.read(effectiveAppSettingProvider).silentLaunch &&
          ref.read(startButtonSelectorStateProvider).hasProfile;
      unawaited(
          StatusBarManager.windowChannel.invokeMethod<void>('ready', silent));
    });
  }

  Future<Object?> _onWindowEvent(MethodCall call) async {
    switch (call.method) {
      case 'preparePanel':
        if (!ref.read(startButtonSelectorStateProvider).hasProfile) {
          return false;
        }
        // Only a visible main window needs a still frame while the live view
        // is in the panel. It stays in memory and is discarded on dismissal.
        if (call.arguments != true) return true;
        final boundary = _boundary.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
        if (boundary == null || !boundary.hasSize) return false;
        final image = await boundary.toImage();
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          return data?.buffer.asUint8List() ?? false;
        } finally {
          image.dispose();
        }
      case 'showPanel':
        render?.resume();
        final navigator = widget.navigatorKey.currentState!;
        if (_panel?.isActive ?? false) return null;
        final route = PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (context, _, __) => CommonScaffold(
            title: AppLocalizations.of(context).locations,
            automaticallyImplyLeading: false,
            enableAppBarScrolledUnderEffect: true,
            extendBody: true,
            body: const ProxiesView(
                onOpenMainWindow: StatusBarManager.showWindow),
            bottomNavigationBar: const HomeActionArea(),
          ),
        );
        _panel = route;
        unawaited(navigator.push(route));
        return null;
      case 'hidePanel':
        final route = _panel;
        _panel = null;
        if (route != null && route.isActive) {
          // Dismiss menus or sheets opened from the panel only.
          route.navigator!
            ..popUntil((r) => r == route)
            ..removeRoute(route);
        }
        return null;
      default:
        throw MissingPluginException(call.method);
    }
  }

  @override
  void dispose() {
    StatusBarManager.windowChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _boundary, child: widget.child);
}
