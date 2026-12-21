import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/models/config.dart';
import 'package:gektusclashx/providers/automatic_motion.dart';
import 'package:gektusclashx/widgets/download_progress.dart';

void main() {
  test('old default becomes automatic and explicit choices round trip', () {
    for (final old in [
      {},
      {'isAnimateToPage': true}
    ]) {
      expect(
          AppSettingProps.fromJson(Map<String, dynamic>.from(old)).motionMode,
          AppMotionMode.automatic);
    }
    for (final mode in AppMotionMode.values) {
      final json = AppSettingProps(motionMode: mode).toJson();
      expect(AppSettingProps.fromJson(json).motionMode, mode);
    }
  });

  test('only sustained slow frames trigger automatic reduction', () {
    final detector = SlowFrameDetector();
    const slow = Duration(milliseconds: 25);
    const fast = Duration(milliseconds: 4);
    for (var i = 0; i < 180; i++) {
      expect(detector.add(slow, fast), isFalse);
    }
    for (var i = 0; i < 120; i++) {
      expect(detector.add(fast, fast), isFalse);
    }
    for (var i = 0; i < 240; i++) {
      expect(detector.add(fast, slow), i == 239);
    }
  });

  testWidgets(
      'wave moves while bytes arrive, rests on stalls and flattens at the ends',
      (tester) async {
    Future<void> show(double value) => tester.pumpWidget(MaterialApp(
          home: Center(
              child: SizedBox(
                  width: 96,
                  child: DownloadProgress(value: value, label: 'Transfer'))),
        ));
    final paint = find.descendant(
        of: find.byType(DownloadProgress), matching: find.byType(CustomPaint));
    await show(.10);
    await tester.pumpAndSettle();
    expect(paint, isNot(paints..path()));
    await show(.58);
    await tester.pump(const Duration(milliseconds: 300));
    expect(paint, paints..path());
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(.75);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await show(.95);
    await tester.pumpAndSettle();
    expect(paint, isNot(paints..path()));
  });

  testWidgets('download wave settles and becomes straight with reduced motion',
      (tester) async {
    Future<void> render(double? value, {bool reduced = false}) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Center(
              child: DownloadProgress(value: value, label: 'Downloading')),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await render(0.12);
    await render(0.58);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
        tester.getSemantics(find.bySemanticsLabel('Downloading')).value, '58%');
    await render(0.58, reduced: true);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .value,
        0.58);
    await render(null, reduced: true);
    expect(tester.takeException(), isNull);
  });
}
