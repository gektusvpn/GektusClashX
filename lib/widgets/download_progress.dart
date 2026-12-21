import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The wave advances with the download. A stalled transfer costs no idle frames.
class DownloadProgress extends StatelessWidget {
  const DownloadProgress({super.key, required this.value, required this.label});

  final double? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onTertiaryContainer;
    final track = color.withValues(alpha: 0.16);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final progress = value?.clamp(0.0, 1.0);
    if (progress == null || reduced) {
      return SizedBox(
        height: 10,
        child: Center(
          child: reduced && progress == null
              ? Semantics(
                  label: label, child: Divider(color: track, thickness: 4))
              : LinearProgressIndicator(
                  value: progress,
                  semanticsLabel: label,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                  color: color,
                  stopIndicatorColor: color,
                  backgroundColor: track,
                ),
        ),
      );
    }
    return Semantics(
      label: label,
      value: '${(progress * 100).round()}%',
      child: _DownloadWave(value: progress, color: color, track: track),
    );
  }
}

// Only mounted for determinate transfers with motion enabled.
class _DownloadWave extends StatefulWidget {
  const _DownloadWave(
      {required this.value, required this.color, required this.track});

  final double value;
  final Color color;
  final Color track;

  @override
  State<_DownloadWave> createState() => _DownloadWaveState();
}

class _DownloadWaveState extends State<_DownloadWave>
    with TickerProviderStateMixin {
  late final AnimationController _fraction;
  late final AnimationController _phase;

  @override
  void initState() {
    super.initState();
    _fraction = AnimationController(vsync: this, value: widget.value);
    _phase = AnimationController.unbounded(vsync: this);
    _advanceWave();
  }

  @override
  void didUpdateWidget(_DownloadWave oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    unawaited(_fraction.animateTo(widget.value,
        duration: const Duration(milliseconds: 180)));
    _advanceWave();
  }

  void _advanceWave() {
    if (widget.value <= .10 || widget.value >= .95) {
      _phase.stop();
      return;
    }
    // One wavelength per second. Additional bytes extend the motion without
    // resetting its phase. No repeating ticker if the transfer stalls.
    unawaited(_phase.animateTo(_phase.value + 1,
        duration: const Duration(seconds: 1)));
  }

  @override
  void dispose() {
    _fraction.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: const Size(double.infinity, 10),
          painter: _WavePainter(_fraction, _phase, widget.color, widget.track,
              rtl: Directionality.of(context) == TextDirection.rtl),
        ),
      );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.fraction, this.phase, this.color, this.track,
      {required this.rtl})
      : super(repaint: Listenable.merge([fraction, phase]));

  final Animation<double> fraction;
  final Animation<double> phase;
  final Color color;
  final Color track;
  final bool rtl;
  final _path = Path();

  @override
  void paint(Canvas canvas, Size size) {
    final value = fraction.value;
    if (size.width <= 4) return;
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final y = size.height / 2;
    final right = size.width - 2;
    final end = 2 + (right - 2) * value;
    final paint = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..color = track;
    if (end + 8 < right) {
      canvas.drawLine(
          Offset(value == 0 ? 2 : end + 8, y), Offset(right, y), paint);
    }
    paint.color = color;
    if (right - end > 4) {
      canvas.drawLine(Offset(right, y), Offset(right, y), paint);
    }
    if (value == 0) return;
    // Ease the wave in and out near the ends so short segments stay legible.
    final amplitude =
        3 * (math.min(value - .10, .95 - value) / .05).clamp(0.0, 1.0);
    if (amplitude == 0) {
      canvas.drawLine(Offset(2, y), Offset(end, y), paint);
      return;
    }
    // The rail has room for only a few periods.
    final wavelength = size.width < 120 ? 24.0 : 40.0;
    final k = 2 * math.pi / wavelength;
    final offset = 2 * math.pi * (phase.value % 1);
    // Interpolate the sine and its slope, including the last partial segment.
    var x = 2.0;
    var py = y - amplitude * math.sin(offset);
    var slope = amplitude * k * math.cos(offset);
    _path
      ..reset()
      ..moveTo(x, py);
    while (x < end) {
      final next = math.min(end, x + wavelength / 4);
      final angle = (next - 2) * k - offset;
      final nextY = y + amplitude * math.sin(angle);
      final nextSlope = amplitude * k * math.cos(angle);
      final dx = (next - x) / 3;
      _path.cubicTo(x + dx, py + dx * slope, next - dx, nextY - dx * nextSlope,
          next, nextY);
      x = next;
      py = nextY;
      slope = nextSlope;
    }
    canvas.drawPath(_path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      fraction != old.fraction ||
      phase != old.phase ||
      color != old.color ||
      track != old.track ||
      rtl != old.rtl;
}
