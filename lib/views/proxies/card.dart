import 'dart:async';
import 'dart:math' as math;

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
    this.compactTitle,
    required this.testUrl,
    required this.proxy,
    required this.groupType,
    required this.type,
    this.isAndroidTV = false,
    this.onMoveUp,
    this.onMoveLeft,
    this.enableSwipe = true,
    this.testDelay = proxyDelayTest,
  });

  final String groupName;
  final String? compactTitle;
  final Proxy proxy;
  final GroupType groupType;
  final ProxyCardType type;
  final String? testUrl;
  final bool isAndroidTV;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveLeft;
  final bool enableSwipe;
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
    _openActions();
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
            child: Consumer(builder: (context, ref, _) {
              final desc = ref.watch(getProxyDescProvider(widget.proxy));
              final color = context.colorScheme.onTertiaryContainer;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  EmojiText(widget.proxy.name,
                      style:
                          context.textTheme.titleSmall?.copyWith(color: color)),
                  if (desc.isNotEmpty && desc != widget.proxy.name)
                    EmojiText(desc,
                        style: context.textTheme.bodySmall
                            ?.copyWith(color: color)),
                ],
              );
            }),
          ),
          ...actions.buildItems(context, showFocusHighlight: _keyboardMenu),
        ],
        child: CallbackShortcuts(
          bindings: {
            // MenuAnchor installs directional shortcuts, so grid boundaries
            // must be handled inside the anchor before geometric traversal.
            if (widget.onMoveUp case final up?)
              const SingleActivator(LogicalKeyboardKey.arrowUp): up,
            if (widget.onMoveLeft case final left?)
              const SingleActivator(LogicalKeyboardKey.arrowLeft): left,
            const SingleActivator(LogicalKeyboardKey.contextMenu): _openActions,
            const SingleActivator(LogicalKeyboardKey.f10, shift: true):
                _openActions,
          },
          child: GestureDetector(
            excludeFromSemantics: true,
            onSecondaryTapUp: (details) => _openActions(details.globalPosition),
            child: GestureDetector(
              excludeFromSemantics: true,
              supportedDevices: _proxyTouchDevices,
              onLongPressStart: (details) =>
                  _openActions(details.globalPosition),
              child: widget.enableSwipe && !widget.isAndroidTV && isMobileView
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
    final strings = appLocalizations;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: MergeSemantics(
          child: Semantics(
        selected: isSelected,
        onLongPress: _openActions,
        customSemanticsActions: canTest
            ? {CustomSemanticsAction(label: strings.testProxyLatency): _test}
            : null,
        child: TVFocusEffect(
          enabled: widget.isAndroidTV,
          scrollAlignment: 0.5,
          borderRadius: BorderRadius.circular(12),
          child: CommonCard(
            onPressed: _changeProxy,
            expressiveSelection: true,
            mouseCursor: SystemMouseCursors.click,
            isSelected: isSelected,
            menuOpen: _menuWidth != null,
            isPending: ref.watch(pendingProxyProvider(widget.groupName)
                .select((name) => name == widget.proxy.name)),
            child: ProxyCardContent(
              compactTitle: widget.compactTitle,
              type: widget.type,
              name: widget.proxy.name,
              description: ref.watch(getProxyDescProvider(widget.proxy)),
              measure: _measure,
              delay: delay,
              isSelected: isSelected,
              showTVMark: showTVMark,
              showComputedMark: showComputedMark,
              testing: _isTesting,
            ),
          ),
        ),
      )),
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

class ProxyCardContent extends StatelessWidget {
  const ProxyCardContent({
    super.key,
    this.compactTitle,
    required this.type,
    required this.name,
    required this.description,
    required this.delay,
    required this.measure,
    this.isSelected = false,
    this.showTVMark = false,
    this.showComputedMark = false,
    this.testing = false,
  });
  final ProxyCardType type;
  final String name;
  final String? compactTitle;
  final String description;
  final int? delay;
  final Measure measure;
  final bool isSelected, showTVMark, showComputedMark, testing;

  // Keep the distinguishing suffix of names like "Germany | Backup".
  // Only compact cards need this. The menu and screen reader keep the full name.
  Widget _title(BuildContext context, int lines) {
    final style = context.textTheme.bodyMedium?.copyWith(
        color: isSelected
            ? context.colorScheme.onSecondaryContainer
            : context.colorScheme.onSurface);
    final title = EmojiText(name,
        maxLines: lines, overflow: TextOverflow.ellipsis, style: style);
    final separator = name.lastIndexOf('|');
    if (lines != 1 || separator <= 0 || separator == name.length - 1) {
      return title;
    }
    return LayoutBuilder(builder: (context, constraints) {
      final painter = TextPainter(
          text: TextSpan(children: emojiTextSpans(name, style: style)),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context))
        ..layout();
      final fits = painter.width <= constraints.maxWidth;
      painter.dispose();
      if (fits) return title;
      final suffix = name.substring(separator + 1).trimLeft();
      final shortTitle = compactTitle;
      if (shortTitle != null &&
          constraints.maxWidth < MediaQuery.textScalerOf(context).scale(140)) {
        return Semantics(
          label: name,
          excludeSemantics: true,
          child: EmojiText(shortTitle,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        );
      }
      return Semantics(
          label: name,
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                  child: EmojiText(name.substring(0, separator).trimRight(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style)),
              ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: constraints.maxWidth * 0.65),
                  child: EmojiText(' | $suffix',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style)),
            ],
          ));
    });
  }

  Widget _description(BuildContext context, int maxLines) => EmojiText(
        description,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: context.textTheme.bodySmall?.copyWith(
          color: isSelected
              ? context.colorScheme.onSecondaryContainer
              : context.colorScheme.onSurfaceVariant,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final delay = this.delay;
    final singleLine = type == ProxyCardType.oneline;
    final titleLines = singleLine || type == ProxyCardType.min ? 1 : 2;
    final flexibleLines =
        type == ProxyCardType.shrink || type == ProxyCardType.expand;
    final descriptionLines = type == ProxyCardType.min ? 1 : 2;
    final titleEnd = showComputedMark ? 32.0 : (showTVMark ? 24.0 : 0.0);
    final strings = appLocalizations;
    final latency = testing || delay == null
        ? null
        : delay < 0
            ? strings.proxyLatencyTimeoutShort
            : delay == 0
                ? '…'
                : strings.proxyLatencyValue(delay);

    final title = SizedBox(
      height: flexibleLines ? null : measure.bodyMediumHeight * titleLines,
      child: _title(context, titleLines),
    );
    final summary = singleLine
        ? title
        : SizedBox(
            height: flexibleLines
                ? null
                : measure.bodySmallHeight * descriptionLines,
            child: _description(context, descriptionLines),
          );
    final withLatency = latency != null
        ? Text(
            latency,
            semanticsLabel: delay == 0
                ? strings.testingProxyLatency
                : delay! < 0
                    ? strings.proxyLatencyTimeout
                    : null,
            maxLines: 1,
            softWrap: false,
            style: proxyLatencyStyle(context).copyWith(
              color: delay == 0
                  ? context.colorScheme.onSurfaceVariant
                  : context.colorScheme.proxyDelayColor(delay!),
            ),
          )
        : null;

    return Stack(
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
          child: SizedBox(
              // Reserve the full height for the card, not individual lines.
              // This keeps the latency beside the last visible description line.
              height: flexibleLines
                  ? measure.bodyMediumHeight * 2 +
                      measure.bodySmallHeight *
                          (type == ProxyCardType.expand ? 2 : 1) +
                      8
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!singleLine) ...[
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: titleEnd),
                      child: title,
                    ),
                    const SizedBox(height: 8),
                  ],
                  Flexible(
                      child: LayoutBuilder(builder: (context, constraints) {
                    // In the three-line layout, a short title leaves both
                    // remaining lines available for the description.
                    final content = flexibleLines &&
                            constraints.maxHeight < 2 * measure.bodySmallHeight
                        ? _description(context, 1)
                        : summary;
                    if (withLatency == null) {
                      return Padding(
                        padding: EdgeInsetsDirectional.only(
                            end: testing
                                ? ExpressiveLoadingIndicator.size + 8
                                : 0),
                        child: content,
                      );
                    }
                    return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: content),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth:
                                    math.max(0, constraints.maxWidth - 8)),
                            child: FittedBox(
                                fit: BoxFit.scaleDown, child: withLatency),
                          ),
                        ]);
                  })),
                ],
              )),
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
            child: _ProxyComputedMark(cardType: type),
          ),
        if (testing)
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
