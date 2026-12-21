import 'dart:async';
import 'dart:io';

import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/providers/state.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:gektusclashx/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_ext/window_ext.dart';
import 'package:window_manager/window_manager.dart';

class WindowManager extends ConsumerStatefulWidget {
  const WindowManager({
    super.key,
    required this.child,
  });
  final Widget child;

  @override
  ConsumerState<WindowManager> createState() => _WindowContainerState();
}

class _WindowContainerState extends ConsumerState<WindowManager>
    with WindowListener, WindowExtListener {
  Timer? _geometryTimer;
  Timer? _displayTimer;

  void _saveWindowGeometry() {
    if (window?.restoringGeometry == true) return;
    _geometryTimer?.cancel();
    _geometryTimer = Timer(const Duration(milliseconds: 200), () async {
      try {
        final props = await window?.captureNormalGeometry();
        if (mounted && props != null) {
          ref.read(windowSettingProvider.notifier).value = props;
        }
      } catch (error) {
        commonPrint.log('capture window geometry failed: $error');
      }
    });
  }

  @override
  void onDisplayChanged() {
    _displayTimer?.cancel();
    _displayTimer = Timer(const Duration(milliseconds: 300), () async {
      await window?.ensureVisibleGeometry();
      if (mounted) _saveWindowGeometry();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      effectiveAppSettingProvider.select((state) => state.autoLaunch),
      (prev, next) {
        if (prev != next) {
          debouncer.call(
            FunctionTag.autoLaunch,
            () {
              autoLaunch?.updateStatus(next);
            },
          );
        }
      },
    );
    // On macOS, we still need windowExtManager for quit handling, but not windowManager
    windowExtManager.addListener(this);
    if (!Platform.isMacOS) {
      windowManager.addListener(this);
    }
  }

  @override
  void onWindowClose() async {
    await globalState.appController.handleBackOrExit();
    super.onWindowClose();
  }

  @override
  void onWindowFocus() {
    super.onWindowFocus();
    commonPrint.log("focus");
    render?.resume();
    if (Platform.isWindows) {
      unawaited(window?.ensureVisibleGeometry().then((_) {
        if (mounted) _saveWindowGeometry();
      }));
    }
  }

  @override
  Future<void> onShouldTerminate() async {
    await globalState.appController.handleExit();
    super.onShouldTerminate();
  }

  @override
  void onWindowMoved() => _saveWindowGeometry();

  @override
  void onWindowResized() => _saveWindowGeometry();

  @override
  void onWindowMinimize() async {
    globalState.appController.savePreferencesDebounce();
    commonPrint.log("minimize");
    render?.pause();
    super.onWindowMinimize();
  }

  @override
  void onWindowRestore() {
    commonPrint.log("restore");
    render?.resume();
    if (Platform.isWindows) onDisplayChanged();
    super.onWindowRestore();
  }

  @override
  Future<void> dispose() async {
    _geometryTimer?.cancel();
    _displayTimer?.cancel();
    windowExtManager.removeListener(this);
    if (!Platform.isMacOS) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }
}

class WindowHeaderContainer extends StatefulWidget {
  const WindowHeaderContainer({
    super.key,
    required this.child,
  });
  final Widget child;

  @override
  State<WindowHeaderContainer> createState() => _WindowHeaderContainerState();
}

class _WindowHeaderContainerState extends State<WindowHeaderContainer>
    with WindowListener {
  bool _isMaximized = false;
  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isLinux) windowManager.addListener(this);
  }

  @override
  void dispose() {
    if (Platform.isLinux) windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _isMaximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _isMaximized = false);

  @override
  void onWindowEnterFullScreen() => setState(() => _isFullScreen = true);

  @override
  void onWindowLeaveFullScreen() => setState(() => _isFullScreen = false);

  @override
  Widget build(BuildContext context) {
    if (Platform.isMacOS) return widget.child;

    final content = Stack(
      children: [
        Column(
          children: [
            SizedBox(height: kHeaderHeight),
            Expanded(child: widget.child),
          ],
        ),
        // The title bar is outside the Navigator's overlay.
        Positioned.fill(
          child: Overlay.wrap(
            child: const Align(
              alignment: Alignment.topCenter,
              child: WindowHeader(),
            ),
          ),
        ),
      ],
    );
    if (!Platform.isLinux) return content;
    return DragToResizeArea(
      resizeEdgeSize: _kWindowResizeEdge,
      enableResizeEdges: _isMaximized || _isFullScreen ? const [] : null,
      child: content,
    );
  }
}

// Width of the top resize grab strip. The header's drag region is inset by this
// amount so the very top edge stays available for resizing the window vertically
// (the native frameless resize border is too thin to catch reliably).
const double _kWindowResizeEdge = 8;

class WindowHeader extends StatefulWidget {
  const WindowHeader({super.key});

  @override
  State<WindowHeader> createState() => _WindowHeaderState();
}

class _WindowHeaderState extends State<WindowHeader> {
  final isMaximizedNotifier = ValueNotifier<bool>(false);
  final isPinNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    if (!Platform.isMacOS) {
      _initNotifier();
    }
  }

  Future<void> _initNotifier() async {
    isMaximizedNotifier.value = await windowManager.isMaximized();
    isPinNotifier.value = await windowManager.isAlwaysOnTop();
  }

  @override
  void dispose() {
    isMaximizedNotifier.dispose();
    isPinNotifier.dispose();
    super.dispose();
  }

  Future<void> _updateMaximized() async {
    final isMaximized = await windowManager.isMaximized();
    switch (isMaximized) {
      case true:
        await windowManager.unmaximize();
        break;
      case false:
        await windowManager.maximize();
        break;
    }
    isMaximizedNotifier.value = await windowManager.isMaximized();
  }

  Future<void> _updatePin() async {
    final isAlwaysOnTop = await windowManager.isAlwaysOnTop();
    await windowManager.setAlwaysOnTop(!isAlwaysOnTop);
    isPinNotifier.value = await windowManager.isAlwaysOnTop();
  }

  Widget _buildActions(BuildContext context) {
    final strings = appLocalizations;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: isPinNotifier,
          builder: (_, isPinned, __) => _WindowControlButton(
            tooltip: isPinned ? strings.unpinWindow : strings.pinWindow,
            icon: isPinned ? Icons.push_pin : Icons.push_pin_outlined,
            onPressed: _updatePin,
          ),
        ),
        _WindowControlButton(
          tooltip: strings.minimizeWindow,
          icon: Icons.remove,
          onPressed: windowManager.minimize,
        ),
        ValueListenableBuilder<bool>(
          valueListenable: isMaximizedNotifier,
          builder: (_, isMaximized, __) => _WindowControlButton(
            tooltip:
                isMaximized ? strings.restoreWindow : strings.maximizeWindow,
            icon: isMaximized ? Icons.filter_none : Icons.crop_square,
            onPressed: _updateMaximized,
          ),
        ),
        _WindowControlButton(
          tooltip: MaterialLocalizations.of(context).closeButtonLabel,
          icon: Icons.close,
          onPressed: () => globalState.appController.handleBackOrExit(),
          isClose: true,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return Material(
      color: Colors.transparent,
      child: Container(
        height: kHeaderHeight,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(
            bottom: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
        ),
        child: Stack(
          children: [
            // Draggable area — inset from the very top so the top resize strip can
            // sit above it; otherwise the drag region swallows the thin native
            // resize border and the window can't be stretched from the top.
            Positioned(
              top: _kWindowResizeEdge,
              left: 0,
              right: 0,
              bottom: 0,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (_) => windowManager.startDragging(),
                onDoubleTap: _updateMaximized,
              ),
            ),
            Row(
              children: [
                const SizedBox(width: 12),
                const Expanded(child: _WindowTitle()),
                _buildActions(context),
              ],
            ),
            // Top resize handle: reliable, comfortably-sized grab zone to resize
            // the window from the top edge.
            if (Platform.isWindows)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: _kWindowResizeEdge,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeUpDown,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanStart: (_) =>
                        windowManager.startResizing(ResizeEdge.top),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WindowControlButton extends StatelessWidget {
  const _WindowControlButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.isClose = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return SizedBox(
      width: 46,
      height: kHeaderHeight,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
        iconSize: 18,
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => isClose && states.contains(WidgetState.hovered)
                ? colors.error
                : null,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => isClose && states.contains(WidgetState.hovered)
                ? colors.onError
                : colors.onSurfaceVariant,
          ),
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(color: colors.primary, width: 2)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _WindowTitle extends ConsumerWidget {
  const _WindowTitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = context.colorScheme;

    final isStart = ref.watch(runTimeProvider.select((state) => state != null));
    final statusText =
        isStart ? appLocalizations.running : appLocalizations.stopped;
    const iconSize = 20.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: statusText,
          preferBelow: true,
          child: Image.asset(
            utils.getTrayIconPath(isRunning: isStart, usePng: true),
            width: iconSize,
            height: iconSize,
            // Keep extra detail for the final downsampling on scaled displays.
            cacheWidth:
                (iconSize * MediaQuery.devicePixelRatioOf(context) * 2).ceil(),
            filterQuality: FilterQuality.high,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class AppIcon extends StatelessWidget {
  const AppIcon({super.key});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 8),
        child: const Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircleAvatar(
                foregroundImage: AssetImage("assets/images/icon.png"),
                backgroundColor: Colors.transparent,
              ),
            ),
            SizedBox(
              width: 8,
            ),
            Text(
              appName,
            ),
          ],
        ),
      );
}
