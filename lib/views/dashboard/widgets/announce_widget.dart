import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/announcement.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/text.dart';
import 'package:gektusclashx/widgets/tv_controls.dart';

class AnnounceWidget extends ConsumerWidget {
  const AnnounceWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(announcementProvider);
    return data == null
        ? const SizedBox.shrink()
        : AnnouncementCard(data: data);
  }
}

typedef _Palette = ({
  Color container,
  Color text,
  Color action,
  Color onAction
});

_Palette _palette(ColorScheme theme, String? color) {
  var scheme = theme;
  var role = color;
  if (color != null && RegExp(r'^#[0-9a-f]{6}$').hasMatch(color)) {
    final seed = Color(0xff000000 | int.parse(color.substring(1), radix: 16));
    scheme = ColorScheme.fromSeed(
      seedColor: seed.harmonizeWith(theme.primary),
      brightness: theme.brightness,
    );
    role = 'primary';
  }
  return switch (role) {
    'primary' => (
        container: scheme.primaryContainer,
        text: scheme.onPrimaryContainer,
        action: scheme.primary,
        onAction: scheme.onPrimary
      ),
    'tertiary' => (
        container: scheme.tertiaryContainer,
        text: scheme.onTertiaryContainer,
        action: scheme.tertiary,
        onAction: scheme.onTertiary
      ),
    _ => (
        container: scheme.secondaryContainer,
        text: scheme.onSecondaryContainer,
        action: scheme.secondary,
        onAction: scheme.onSecondary
      ),
  };
}

class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({super.key, required this.data, this.onOpen});

  final Announcement data;
  final ValueChanged<Uri>? onOpen;

  void _open(Uri url) {
    if (onOpen != null) {
      onOpen!(url);
    } else {
      unawaited(globalState.openUrl(url.toString()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _palette(theme.colorScheme, data.color);
    final body = theme.textTheme.bodyMedium!.copyWith(color: colors.text);
    final title = data.title;
    final button = data.button;
    final aurora = data.aurora && !MediaQuery.highContrastOf(context);
    final card = Material(
      color: aurora ? Colors.transparent : colors.container,
      borderRadius: _cardRadius,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Semantics(
                header: true,
                child: EmojiText(title,
                    style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600, color: colors.text)),
              ),
              const SizedBox(height: 8),
            ],
            Text.rich(
              TextSpan(children: [
                for (final run in announcementRuns(data.text))
                  ..._spans(run, body),
              ]),
              style: body,
            ),
            if (button != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: () => _open(button.url),
                  onFocusChange: (focused) {
                    if (focused) revealTVFocus(context);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.action,
                    foregroundColor: colors.onAction,
                    iconColor: colors.onAction,
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text.rich(
                      TextSpan(children: emojiTextSpans(button.label))),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (!aurora) return card;
    return Stack(children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: _Aurora(
            key: ValueKey((title, data.text, data.color)),
            colors: colors,
          ),
        ),
      ),
      card,
    ]);
  }

  Iterable<InlineSpan> _spans(AnnouncementRun run, TextStyle body) {
    final url = run.url;
    final style = body.copyWith(
      fontWeight: run.bold
          ? FontWeight.w700
          : url != null
              ? FontWeight.w600
              : null,
      fontStyle: run.italic ? FontStyle.italic : null,
      decoration: url == null ? null : TextDecoration.underline,
      decorationColor: body.color,
    );
    final spans = emojiTextSpans(run.text, style: style);
    if (url == null) return spans;
    // A real focus target makes inline links usable with Tab and a TV remote.
    return [
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Semantics(
          link: true,
          child: Builder(
              builder: (context) => InkWell(
                    mouseCursor: WidgetStateMouseCursor.clickable,
                    onTap: () => _open(url),
                    onFocusChange: (focused) {
                      if (focused) revealTVFocus(context);
                    },
                    borderRadius: BorderRadius.circular(4),
                    child: Text.rich(TextSpan(children: spans)),
                  )),
        ),
      ),
    ];
  }
}

const _cardRadius = BorderRadius.all(Radius.circular(20));

class _Aurora extends StatefulWidget {
  const _Aurora({super.key, required this.colors});
  final _Palette colors;

  @override
  State<_Aurora> createState() => _AuroraState();
}

class _AuroraState extends State<_Aurora>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _phase =
      AnimationController(vsync: this, duration: const Duration(seconds: 12));
  ScrollPosition? _scroll;
  bool _enabled = false;
  bool _checkPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    final scroll = _enabled
        ? Scrollable.maybeOf(context, axis: Axis.vertical)?.position
        : null;
    if (_scroll != scroll) {
      _scroll?.removeListener(_checkVisibility);
      _scroll = scroll;
      _scroll?.addListener(_checkVisibility);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _checkVisibility();

  @override
  void didChangeMetrics() => _checkVisibility();

  bool get _canAnimate =>
      _enabled &&
      switch (WidgetsBinding.instance.lifecycleState) {
        AppLifecycleState.hidden ||
        AppLifecycleState.paused ||
        AppLifecycleState.detached =>
          false,
        _ => true,
      };

  // Scroll events precede layout. Check the final bounds once per scroll or
  // layout frame, never on each tick of the background animation.
  void _checkVisibility() {
    if (!_canAnimate) {
      _phase.stop();
      return;
    }
    if (_checkPending) return;
    _checkPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPending = false;
      if (!mounted || !_canAnimate) return;
      if (!_isVisible()) {
        _phase.stop();
      } else if (!_phase.isAnimating) {
        // repeat() resumes from the current value, excluding time spent hidden.
        unawaited(_phase.repeat());
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool _isVisible() {
    final box = context.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        box.size.isEmpty) {
      return false;
    }
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return true;
    final bounds = MatrixUtils.transformRect(
        box.getTransformTo(viewport), box.paintBounds);
    return bounds.overlaps(viewport.paintBounds);
  }

  @override
  void dispose() {
    _scroll?.removeListener(_checkVisibility);
    WidgetsBinding.instance.removeObserver(this);
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _checkVisibility();
    return CustomPaint(painter: _AuroraPainter(_phase, widget.colors));
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.phase, this.colors)
      : warm = _accent(colors, -72),
        cool = _accent(colors, 86),
        super(repaint: phase);

  final Animation<double> phase;
  final _Palette colors;
  final Color warm;
  final Color cool;

  // Keep the card's foreground fixed while the highlights pass under it.
  static Color _accent(_Palette colors, double shift) {
    final base = HSLColor.fromColor(colors.container);
    final text = colors.text.computeLuminance() + .05;
    final dark = text > colors.container.computeLuminance() + .05;
    var accent =
        HSLColor.fromAHSL(1, (base.hue + shift) % 360, .76, dark ? .36 : .79)
            .toColor();
    for (var i = 0; i < 10; i++) {
      final bg = accent.computeLuminance() + .05;
      if ((dark ? text / bg : bg / text) >= 4.6) break;
      accent = Color.lerp(accent, dark ? Colors.black : Colors.white, .12)!;
    }
    return accent;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = _cardRadius.toRRect(Offset.zero & size);
    final paint = Paint()..color = colors.container;
    canvas.drawRRect(bounds, paint);
    final angle = math.pi * 2 * phase.value;
    final x = .5 + .45 * math.cos(angle);
    final y = .5 + .52 * math.sin(angle + .65);
    final radius = size.longestSide * .82;
    void glow(Color color, double x, double y) {
      paint.shader = ui.Gradient.radial(
        Offset(x * size.width, y * size.height),
        radius,
        [color, color.withValues(alpha: 0)],
      );
      canvas.drawRRect(bounds, paint);
    }

    glow(warm, x, y);
    glow(cool, 1 - x, 1 - y);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.colors != colors || old.phase != phase;
}
