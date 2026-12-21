import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

const _morphInterval = Duration(milliseconds: 650);
const _rotationDuration = Duration(milliseconds: 4666);

/// A short, indeterminate wait inside a control that supplies the surface.
class ExpressiveLoadingIndicator extends StatefulWidget {
  const ExpressiveLoadingIndicator({
    super.key,
    required this.color,
    required this.semanticsLabel,
    required this.placeholder,
  }) : dimension = size;

  ExpressiveLoadingIndicator.page(
    BuildContext context, {
    super.key,
    required this.semanticsLabel,
  })  : dimension = 48,
        color = Theme.of(context).colorScheme.primary,
        placeholder = const SizedBox.shrink();

  final double dimension;

  static const size = 24.0;

  final Color color;
  final String semanticsLabel;
  final Widget placeholder;

  @override
  State<ExpressiveLoadingIndicator> createState() =>
      _ExpressiveLoadingIndicatorState();
}

class _ExpressiveLoadingIndicatorState extends State<ExpressiveLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  late final Timer _showTimer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: _morphInterval);
    _showTimer = Timer(const Duration(milliseconds: 200), () {
      setState(() => _visible = true);
      _updateMotion();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotion();
  }

  void _updateMotion() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
    } else if (_visible && !_motion.isAnimating) {
      unawaited(_motion.repeat());
    }
  }

  @override
  void dispose() {
    _showTimer.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: widget.dimension,
        child: !_visible
            ? Center(child: widget.placeholder)
            : Semantics(
                container: true,
                liveRegion: true,
                role: SemanticsRole.loadingSpinner,
                label: widget.semanticsLabel,
                child: ExcludeSemantics(
                  child: MediaQuery.disableAnimationsOf(context)
                      ? Icon(Icons.hourglass_top_rounded,
                          size: widget.dimension * .75, color: widget.color)
                      : RepaintBoundary(
                          child: CustomPaint(
                            painter:
                                _LoadingShapePainter(_motion, widget.color),
                          ),
                        ),
                ),
              ),
      );
}

class _LoadingShapePainter extends CustomPainter {
  _LoadingShapePainter(this.motion, this.color) : super(repaint: motion);

  static final _spring = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 200, ratio: .6),
    0,
    1,
    0,
    snapToEnd: true,
    tolerance: const Tolerance(distance: .01, velocity: .1),
  );
  static const _samples = 72;
  static final _shapes = [
    _contour(lobes: 12, depth: 0.10),
    _contour(lobes: 9, depth: 0.07),
    _contour(pentagon: true),
    _contour(yScale: 0.53, exponent: 0.67),
    _contour(lobes: 8, depth: 0.15),
    _contour(lobes: 4, depth: 0.15),
    _contour(yScale: 0.68),
  ];

  final _path = Path();
  late final _paint = Paint()..color = color;
  final AnimationController motion;
  final Color color;

  // Match angular samples so each contour morphs continuously into the next.
  static List<Offset> _contour({
    bool pentagon = false,
    int lobes = 0,
    double depth = 0,
    double yScale = 1,
    double exponent = 1,
  }) =>
      List.generate(_samples, (index) {
        final angle = index * 2 * math.pi / _samples;
        final x = math.cos(angle);
        final y = math.sin(angle);
        const halfSide = math.pi / 5;
        final radius = pentagon
            ? math.cos(halfSide) /
                math.cos((angle + math.pi / 2) % (2 * halfSide) - halfSide)
            : 1 - depth * (1 - math.cos(lobes * angle));
        return Offset(
          x.sign * math.pow(x.abs(), exponent) * radius,
          y.sign * math.pow(y.abs(), exponent) * radius * yScale,
        );
      }, growable: false);

  @override
  void paint(Canvas canvas, Size size) {
    // One clock, two independent periods. A full cycle of shapes need not
    // coincide with a full revolution, so neither angle resets at the seam.
    final micros = (motion.lastElapsedDuration ?? Duration.zero).inMicroseconds;
    final step = micros ~/ _morphInterval.inMicroseconds;
    final index = step % _shapes.length;
    final progress = _spring.x((micros % _morphInterval.inMicroseconds) /
        Duration.microsecondsPerSecond);
    final spin = micros %
        _rotationDuration.inMicroseconds /
        _rotationDuration.inMicroseconds;
    final angle = 2 * math.pi * spin + (step % 4 + progress) * math.pi / 2;
    final current = _shapes[index];
    final next = _shapes[(index + 1) % _shapes.length];
    Offset point(int index) =>
        Offset.lerp(current[index], next[index], progress)!;

    var previous = point(0);
    final start = (point(_samples - 1) + previous) / 2;
    final path = _path
      ..reset()
      ..moveTo(start.dx, start.dy);
    for (var index = 1; index < _samples; index++) {
      final current = point(index);
      final midpoint = (previous + current) / 2;
      path.quadraticBezierTo(
          previous.dx, previous.dy, midpoint.dx, midpoint.dy);
      previous = current;
    }
    path
      ..quadraticBezierTo(previous.dx, previous.dy, start.dx, start.dy)
      ..close();
    final radius = size.shortestSide * (38 / 48) / 2;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(angle)
      ..scale(radius)
      ..drawPath(path, _paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_LoadingShapePainter oldDelegate) =>
      oldDelegate.motion != motion || oldDelegate.color != color;
}
