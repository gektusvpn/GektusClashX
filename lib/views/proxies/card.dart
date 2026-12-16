import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, PointerDeviceKind;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/common.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class ProxyCard extends ConsumerStatefulWidget {
  const ProxyCard({
    super.key,
    required this.groupName,
    required this.testUrl,
    required this.proxy,
    required this.groupType,
    required this.type,
    this.isAndroidTV = false,
    this.testDelay = proxyDelayTest,
  });

  final String groupName;
  final Proxy proxy;
  final GroupType groupType;
  final ProxyCardType type;
  final String? testUrl;
  final bool isAndroidTV;
  final Future<void> Function(Proxy proxy, String? testUrl) testDelay;

  @override
  ConsumerState<ProxyCard> createState() => _ProxyCardState();
}

class _ProxyCardState extends ConsumerState<ProxyCard> {
  bool _isTesting = false;
  final _menu = MenuController();
  bool _keyboardMenu = false;
  double? _menuWidth;
  LocalHistoryEntry? _history;

  @override
  void dispose() {
    final history = _history;
    _history = null;
    history?.remove();
    super.dispose();
  }

  void _menuClosed() {
    final history = _history;
    _history = null;
    history?.remove();
    if (mounted) setState(() => _menuWidth = null);
  }

  Measure get _measure => globalState.measure;
  int? get _delay => ref.read(
        getDelayProvider(proxyName: widget.proxy.name, testUrl: widget.testUrl),
      );

  Future<void> _test() async {
    if (_isTesting || _delay == 0) return;
    setState(() => _isTesting = true);
    try {
      await widget.testDelay(widget.proxy, widget.testUrl);
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  void _changeProxy() {
    final type = widget.groupType;
    if (type.isComputedSelected || type == GroupType.Selector) {
      final current = ref.read(getProxyNameProvider(widget.groupName));
      final next = type.isComputedSelected && current == widget.proxy.name
          ? ''
          : widget.proxy.name;
      unawaited(globalState.appController.changeProxy(widget.groupName, next));
      return;
    }
    globalState.showNotifier(appLocalizations.notSelectedTip);
  }

  CommonPopupMenu _actions(bool enabled) => CommonPopupMenu(
        vibrant: true,
        items: [
          PopupMenuItemData(
            icon: Icons.speed_rounded,
            label: appLocalizations.testProxyLatency,
            onPressed: enabled ? () => unawaited(_test()) : null,
          ),
        ],
      );

  void _openActions([Offset? pointer]) {
    if (_menu.isOpen) {
      _menu.close();
      return;
    }
    final overlay = Overlay.of(context, rootOverlay: true)
        .context
        .findRenderObject()! as RenderBox;
    final card = context.findRenderObject()! as RenderBox;
    final origin = card.localToGlobal(Offset.zero, ancestor: overlay);
    final point = pointer == null
        ? origin + Offset(0, card.size.height)
        : overlay.globalToLocal(pointer);
    final width = _actions(true).width(context);
    const inset = 8.0;
    final gap = pointer == null ? 0.0 : inset;
    final right = point.dx + gap;
    final maxLeft = math.max(inset, overlay.size.width - width - inset);
    final x = (right <= maxLeft ? right : point.dx - gap - width)
        .clamp(inset, maxLeft);
    setState(() {
      _keyboardMenu = pointer == null;
      _menuWidth = width;
    });
    _menu.open(position: Offset(x, point.dy + 4) - origin);
    final route = ModalRoute.of(context);
    if (route != null && _menu.isOpen) {
      final entry = LocalHistoryEntry(
          impliesAppBarDismissal: false,
          onRemove: () {
            if (_history == null) return;
            _history = null;
            _menu.close();
          });
      _history = entry;
      route.addLocalHistoryEntry(entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final delay = ref.watch(
      getDelayProvider(proxyName: widget.proxy.name, testUrl: widget.testUrl),
    );
    final isSelected =
        ref.watch(getSelectedProxyNameProvider(widget.groupName)) ==
            widget.proxy.name;
    final showComputedMark = !widget.isAndroidTV &&
        widget.groupType.isComputedSelected &&
        ref.watch(getProxyNameProvider(widget.groupName)) == widget.proxy.name;
    final showTVMark = widget.isAndroidTV && isSelected;
    final isMobileView = ref.watch(isMobileViewProvider);
    final canTest = !_isTesting && delay != 0;
    final card = _buildCard(
      context,
      delay,
      canTest: canTest,
      isSelected: isSelected,
      showComputedMark: showComputedMark,
      showTVMark: showTVMark,
    );

    final actions = _actions(canTest);
    return MenuAnchor(
        controller: _menu,
        useRootOverlay: true,
        crossAxisUnconstrained: false,
        consumeOutsideTap: true,
        clipBehavior: Clip.antiAlias,
        onClose: _menuClosed,
        style: actions.menuStyle(context, fixedWidth: _menuWidth ?? 200),
        menuChildren: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: EmojiText(widget.proxy.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelMedium
                    ?.copyWith(color: context.colorScheme.onTertiaryContainer)),
          ),
          ...actions.buildItems(context, showFocusHighlight: _keyboardMenu),
        ],
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.contextMenu): _openActions,
            const SingleActivator(LogicalKeyboardKey.f10, shift: true):
                _openActions,
          },
          child: GestureDetector(
            onSecondaryTapUp: (details) => _openActions(details.globalPosition),
            child: GestureDetector(
              supportedDevices: _proxyTouchDevices,
              onLongPressStart: (details) =>
                  _openActions(details.globalPosition),
              child: !widget.isAndroidTV && isMobileView
                  ? _ProxyLatencySwipe(
                      onTest: canTest ? _test : null,
                      child: card,
                    )
                  : card,
            ),
          ),
        ));
  }

  Widget _buildCard(
    BuildContext context,
    int? delay, {
    required bool canTest,
    required bool isSelected,
    required bool showComputedMark,
    required bool showTVMark,
  }) {
    final singleLine = widget.type == ProxyCardType.oneline;
    final titleLines = singleLine || widget.type == ProxyCardType.min ? 1 : 2;
    final descriptionLines = widget.type == ProxyCardType.expand ? 2 : 1;
    final titleEnd = showComputedMark ? 32.0 : (showTVMark ? 24.0 : 0.0);
    final strings = appLocalizations;
    final latency = _isTesting || delay == null || delay == 0
        ? null
        : delay < 0
            ? strings.proxyLatencyTimeoutShort
            : strings.proxyLatencyValue(delay);

    final title = SizedBox(
      height: _measure.bodyMediumHeight * titleLines,
      child: EmojiText(
        widget.proxy.name,
        maxLines: titleLines,
        overflow: TextOverflow.ellipsis,
        style: context.textTheme.bodyMedium,
      ),
    );
    final summary = singleLine
        ? title
        : SizedBox(
            height: _measure.bodySmallHeight * descriptionLines,
            child: _ProxyDesc(
              proxy: widget.proxy,
              maxLines: descriptionLines,
            ),
          );
    final withLatency = latency != null
        ? Text(
            latency,
            semanticsLabel: delay! < 0 ? strings.proxyLatencyTimeout : null,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: context.colorScheme.proxyDelayColor(delay),
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          )
        : null;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Semantics(
        selected: isSelected,
        customSemanticsActions: canTest
            ? {CustomSemanticsAction(label: strings.testProxyLatency): _test}
            : null,
        child: TVFocusEffect(
          enabled: widget.isAndroidTV,
          scrollAlignment: 0.5,
          borderRadius: BorderRadius.circular(12),
          child: CommonCard(
            onPressed: _changeProxy,
            mouseCursor: SystemMouseCursors.click,
            isSelected: isSelected,
            menuOpen: _menuWidth != null,
            isPending: ref.watch(pendingProxyProvider(widget.groupName)
                .select((name) => name == widget.proxy.name)),
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                Container(
                  alignment: AlignmentDirectional.centerStart,
                  padding: EdgeInsetsDirectional.fromSTEB(
                    12,
                    8,
                    singleLine ? 12 + titleEnd : 12,
                    8,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!singleLine) ...[
                        Padding(
                          padding: EdgeInsetsDirectional.only(end: titleEnd),
                          child: title,
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (withLatency != null)
                        LayoutBuilder(
                          builder: (_, constraints) => Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(child: summary),
                              const SizedBox(width: 8),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.6,
                                ),
                                child: withLatency,
                              ),
                            ],
                          ),
                        )
                      else
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: _isTesting
                                ? ExpressiveLoadingIndicator.size + 8
                                : 0,
                          ),
                          child: summary,
                        ),
                    ],
                  ),
                ),
                if (showTVMark)
                  PositionedDirectional(
                    top: 10,
                    end: 12,
                    child: Icon(Icons.check_circle_rounded,
                        size: 18, color: context.colorScheme.primary),
                  ),
                if (showComputedMark)
                  PositionedDirectional(
                    top: 0,
                    end: 4,
                    child: _ProxyComputedMark(cardType: widget.type),
                  ),
                if (_isTesting)
                  PositionedDirectional(
                    bottom: singleLine ? null : 6,
                    end: singleLine ? 12 + titleEnd : 12,
                    child: IgnorePointer(
                      child: ExpressiveLoadingIndicator(
                        color: isSelected
                            ? context.colorScheme.onSecondaryContainer
                            : context.colorScheme.onSurface,
                        semanticsLabel: strings.testingProxyLatency,
                        placeholder: const SizedBox.shrink(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _proxyTouchDevices = {
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
};

class _ProxyLatencySwipe extends StatefulWidget {
  const _ProxyLatencySwipe({required this.onTest, required this.child});

  final VoidCallback? onTest;
  final Widget child;

  @override
  State<_ProxyLatencySwipe> createState() => _ProxyLatencySwipeState();
}

class _ProxyLatencySwipeState extends State<_ProxyLatencySwipe> {
  static const _revealWidth = 56.0;
  static const _triggerDistance = 42.0;

  double _reveal = 0;
  bool _dragging = false;

  void _endSwipe({required bool commit}) {
    final shouldTest = commit && _reveal >= _triggerDistance;
    setState(() {
      _reveal = 0;
      _dragging = false;
    });
    if (shouldTest) widget.onTest?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTest != null;
    final direction = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final duration = _dragging || MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        if (enabled)
          _StartToEndDrag:
              GestureRecognizerFactoryWithHandlers<_StartToEndDrag>(
            _StartToEndDrag.new,
            (recognizer) {
              recognizer
                ..direction = direction
                ..onStart = (_) {
                  setState(() => _dragging = true);
                }
                ..onUpdate = (details) {
                  setState(() {
                    _reveal = (_reveal + details.delta.dx * direction)
                        .clamp(0, _revealWidth)
                        .toDouble();
                  });
                }
                ..onEnd = (_) {
                  _endSwipe(commit: true);
                }
                ..onCancel = () {
                  _endSwipe(commit: false);
                };
            },
          ),
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: enabled ? _reveal : 0),
        duration: duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
        builder: (context, reveal, child) {
          final colors = context.colorScheme;
          final armed = reveal >= _triggerDistance;
          return ClipRSuperellipse(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            child: Stack(
              children: [
                if (reveal > 0)
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: reveal,
                    child: ColoredBox(
                      color: armed
                          ? colors.primaryContainer
                          : colors.secondaryContainer,
                      child: Center(
                        child: Icon(
                          Icons.speed_rounded,
                          color: armed
                              ? colors.onPrimaryContainer
                              : colors.onSecondaryContainer,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                Transform.translate(
                  key: const ValueKey('proxy-swipe-card'),
                  offset: Offset(reveal * direction, 0),
                  child: child,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StartToEndDrag extends HorizontalDragGestureRecognizer {
  _StartToEndDrag() : super(supportedDevices: _proxyTouchDevices) {
    dragStartBehavior = DragStartBehavior.down;
    onlyAcceptDragOnThreshold = true;
  }

  int direction = 1;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      globalDistanceMoved * direction > 0 &&
      super.hasSufficientGlobalDistanceToAccept(
          pointerDeviceKind, deviceTouchSlop);
}

class _ProxyDesc extends ConsumerWidget {
  const _ProxyDesc({required this.proxy, required this.maxLines});

  final Proxy proxy;
  final int maxLines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desc = ref.watch(
      getProxyDescProvider(proxy),
    );
    return EmojiText(
      desc,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: context.textTheme.bodySmall?.copyWith(
        color: context.textTheme.bodySmall?.color?.opacity80,
      ),
    );
  }
}

class _ProxyComputedMark extends StatelessWidget {
  const _ProxyComputedMark({required this.cardType});

  final ProxyCardType cardType;

  @override
  Widget build(BuildContext context) {
    final margin = cardType == ProxyCardType.oneline
        ? const EdgeInsets.fromLTRB(8, 4, 8, 8)
        : const EdgeInsets.all(8);

    return Container(
      alignment: Alignment.topRight,
      margin: margin,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.secondaryContainer,
        ),
        child: const SelectIcon(),
      ),
    );
  }
}
