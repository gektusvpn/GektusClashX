import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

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
    _motion =
        AnimationController(vsync: this, duration: const Duration(seconds: 4));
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
                      : CustomPaint(
                          painter: _LoadingShapePainter(_motion, widget.color),
                        ),
                ),
              ),
      );
}

class _LoadingShapePainter extends CustomPainter {
  _LoadingShapePainter(this.motion, this.color) : super(repaint: motion);

  static const _samples = 72;
  static final _shapes = [
    _contour(lobes: 12, depth: 0.10),
    _contour(lobes: 9, depth: 0.07),
    _contour(lobes: 5, depth: 0.065),
    _contour(yScale: 0.53, exponent: 0.67),
    _contour(lobes: 8, depth: 0.15),
    _contour(lobes: 4, depth: 0.15),
    _contour(yScale: 0.68),
  ];

  final Animation<double> motion;
  final Color color;

  // Match angular samples so each contour morphs continuously into the next.
  static List<Offset> _contour({
    int lobes = 0,
    double depth = 0,
    double yScale = 1,
    double exponent = 1,
  }) =>
      List.generate(_samples, (index) {
        final angle = index * 2 * math.pi / _samples;
        final x = math.cos(angle);
        final y = math.sin(angle);
        final radius = 1 - depth * (1 - math.cos(lobes * angle));
        return Offset(
          x.sign * math.pow(x.abs(), exponent) * radius,
          y.sign * math.pow(y.abs(), exponent) * radius * yScale,
        );
      }, growable: false);

  @override
  void paint(Canvas canvas, Size size) {
    final phase = motion.value * _shapes.length;
    final index = phase.floor() % _shapes.length;
    final progress = Curves.easeInOutCubic.transform(phase - phase.floor());
    final current = _shapes[index];
    final next = _shapes[(index + 1) % _shapes.length];
    Offset point(int index) =>
        Offset.lerp(current[index], next[index], progress)!;

    var previous = point(_samples - 1);
    final start = (previous + point(0)) / 2;
    final path = Path()..moveTo(start.dx, start.dy);
    for (var index = 0; index < _samples; index++) {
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
      ..rotate(2 * math.pi * motion.value)
      ..scale(radius)
      ..drawPath(path, Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(_LoadingShapePainter oldDelegate) =>
      oldDelegate.motion != motion || oldDelegate.color != color;
}
