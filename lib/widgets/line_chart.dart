import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:gektusclashx/common/color.dart';

class Point {
  const Point(this.x, this.y);
  final double x;
  final double y;
}

class LineChart extends StatefulWidget {
  const LineChart({
    super.key,
    this.gradient = false,
    required this.points,
    required this.color,
    this.duration = Duration.zero,
  });
  final List<Point> points;
  final Color color;
  final Duration duration;
  final bool gradient;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  List<Point> prevPoints = [];
  List<Point> points = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    points = widget.points;
    prevPoints = points;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void didUpdateWidget(LineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (widget.points != points) {
      prevPoints = points;
      points = widget.points;
      if (widget.duration == Duration.zero ||
          MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        unawaited(_controller.forward(from: 0));
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: LineChartPainter(
            prevPoints: prevPoints,
            points: points,
            progress: _controller.view,
            gradient: widget.gradient,
            color: widget.color,
          ),
          child: const SizedBox.expand(),
        ),
      );
}

class LineChartPainter extends CustomPainter {
  LineChartPainter({
    required this.prevPoints,
    required this.points,
    required this.progress,
    required this.color,
    required this.gradient,
  }) : super(repaint: progress);
  final List<Point> prevPoints;
  final List<Point> points;
  final Animation<double> progress;
  final Color color;
  final bool gradient;

  // Normalization depends on the samples, not the animation frame.
  late final _previous = getRenderPoints(prevPoints);
  late final _current = getRenderPoints(points);

  List<Point> getRenderPoints(List<Point> points) {
    if (points.isEmpty) return [];
    var maxX = points[0].x;
    var minX = points[0].x;
    var maxY = points[0].y;
    var minY = points[0].y;

    for (final point in points) {
      if (point.x > maxX) maxX = point.x;
      if (point.x < minX) minX = point.x;
      if (point.y > maxY) maxY = point.y;
      if (point.y < minY) minY = point.y;
    }

    return points.map((e) {
      var x = (e.x - minX) / (maxX - minX);
      if (x.isNaN) x = 0;
      var y = (e.y - minY) / (maxY - minY);
      if (y.isNaN) y = 0;
      return Point(x, y);
    }).toList();
  }

  List<Point> getInterpolatePoints(double t) {
    if (t == 1 || identical(prevPoints, points)) return _current;
    return List.generate(_current.length, (i) {
      if (i >= _previous.length) return _current[i];
      final x = lerpDouble(_previous[i].x, _current[i].x, t)!;
      final y = lerpDouble(_previous[i].y, _current[i].y, t)!;
      return Point(x, y);
    });
  }

  Path getPath(List<Point> points, Size size) {
    final path = Path()
      ..moveTo(points[0].x * size.width, (1 - points[0].y) * size.height);

    for (var i = 1; i < points.length - 1; i++) {
      final nextPoint = points[i + 1];
      final currentPoint = points[i];
      final midX = (currentPoint.x + nextPoint.x) / 2;
      final midY = (currentPoint.y + nextPoint.y) / 2;

      path.quadraticBezierTo(
        currentPoint.x * size.width,
        (1 - currentPoint.y) * size.height,
        midX * size.width,
        (1 - midY) * size.height,
      );
    }

    path.lineTo(points.last.x * size.width, (1 - points.last.y) * size.height);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.isEmpty) return;
    const strokeWidth = 2.0;
    final chartSize = Size(size.width, size.height * 0.7);
    final path = getPath(getInterpolatePoints(progress.value), chartSize);

    if (gradient) {
      final fillPath = Path.from(path)
        ..lineTo(size.width, size.height + strokeWidth * 2)
        ..lineTo(0, size.height + strokeWidth * 2)
        ..close();

      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.opacity38,
          color.opacity10,
        ],
      );

      final shader = gradient.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height + strokeWidth * 2),
      );

      canvas.drawPath(
          fillPath,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.fill);
    }

    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(covariant LineChartPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.prevPoints != prevPoints ||
      oldDelegate.points != points ||
      oldDelegate.color != color ||
      oldDelegate.gradient != gradient;
}
