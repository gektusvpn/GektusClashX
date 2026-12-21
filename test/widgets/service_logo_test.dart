import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/service_logo_cache.dart';
import 'package:gektusclashx/widgets/service_logo.dart';

class _LogoCache extends Fake implements ServiceLogoCache {
  // A two-frame WebP, red then blue, looping every 200 ms.
  final bytes = base64Decode(
    'UklGRoQAAABXRUJQVlA4WAoAAAACAAAAAQAAAQAAQU5JTQYAAAD/////AABBTk1GKAAAAAAAAAAA'
    'AAEAAAEAAGQAAAJWUDhMDwAAAC8BQAAABxD9j/4HIqL/AQBBTk1GKAAAAAAAAAAAAAEAAAEAAGQA'
    'AABWUDhMDwAAAC8BQAAABxDR//4HIqL/AQA=',
  );
  int loads = 0;

  @override
  Uint8List get(String url) => bytes;

  @override
  Future<Uint8List> load(String url) async {
    loads++;
    return bytes;
  }
}

void main() {
  testWidgets('reduced motion restores the first frame without reloading',
      (tester) async {
    final cache = _LogoCache();
    final logo =
        ServiceLogoImage(url: 'https://example.org/logo.webp', cache: cache);
    Future<void> show({required bool reduced}) => tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: logo,
          ),
        );

    ui.Image? frame() => tester.widget<RawImage>(find.byType(RawImage)).image;

    Future<void> waitForFrame(ui.Image? previous) async {
      for (var i = 0; i < 50 && frame() == previous; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 2)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(frame(), isNotNull);
      expect(frame(), isNot(same(previous)));
    }

    Future<void> checkColor(List<int> rgba) async {
      final pixels = await tester.runAsync(() => frame()!.toByteData());
      expect(pixels!.buffer.asUint8List(0, 4), rgba);
    }

    await show(reduced: false);
    await waitForFrame(null);
    await waitForFrame(frame());
    await checkColor([0, 0, 255, 255]);

    final blue = frame();
    await show(reduced: true);
    await waitForFrame(blue);
    await checkColor([255, 0, 0, 255]);
    final still = frame();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(frame(), same(still));
    expect(tester.binding.hasScheduledFrame, isFalse);

    await show(reduced: false);
    await waitForFrame(still);
    await waitForFrame(frame());
    expect(cache.loads, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
