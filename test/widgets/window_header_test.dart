import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/constant.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/manager/window_manager.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:window_manager/window_manager.dart' show DragToResizeArea;

class _TestRunTime extends RunTime {
  @override
  int? build() => null;

  @override
  void onUpdate(int? value) {}
}

Widget _testWindow({VoidCallback? onBodyTap}) => ProviderScope(
      overrides: [runTimeProvider.overrideWith(_TestRunTime.new)],
      child: MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: AppLocalizations.delegate.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => WindowHeaderContainer(child: child!),
        home: Scaffold(
          body: Center(
            child: TextButton(onPressed: onBodyTap, child: const Text('Body')),
          ),
        ),
      ),
    );

void main() {
  const manager = MethodChannel('window_manager');
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(manager, (call) async {
      calls.add(call);
      return false;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(manager, null);
  });

  testWidgets('the title stays constant and the tray artwork follows VPN state',
      (tester) async {
    await tester.pumpWidget(_testWindow());
    await tester.pumpAndSettle();
    final header = find.byType(WindowHeader);
    final container = ProviderScope.containerOf(tester.element(header));

    void expectTitleWithIcon(String status, String artwork) {
      expect(find.descendant(of: header, matching: find.text(appName)),
          findsOneWidget);
      expect(find.descendant(of: header, matching: find.text(status)),
          findsNothing);
      final image = find.descendant(
          of: find.byTooltip(status), matching: find.byType(Image));
      final provider = tester.widget<Image>(image).image;
      final asset = (provider is ResizeImage
          ? provider.imageProvider
          : provider) as AssetImage;
      expect(asset.assetName, 'assets/images/icon_tray_$artwork.png');
    }

    expectTitleWithIcon('Остановлено', 'stop');
    container.read(runTimeProvider.notifier).value = 1000;
    await tester.pumpAndSettle();
    expectTitleWithIcon('Запущено', 'start');
  }, skip: Platform.isMacOS);

  testWidgets('VPN status tooltip survives resize and leaves the body usable',
      (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(1440, 960);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var bodyTaps = 0;
    await tester.pumpWidget(_testWindow(onBodyTap: () => bodyTaps++));
    await tester.pumpAndSettle();

    final icon = find.byTooltip('Остановлено');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(icon));
    await tester.pumpAndSettle();
    final tooltip = find.text('Остановлено');
    final header = find.byType(WindowHeader);
    expect(tooltip, findsOneWidget);
    expect(tester.getTopLeft(tooltip).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(header).dy));

    tester.view.physicalSize = const Size(780, 870);
    await tester.pumpAndSettle();
    expect(tooltip, findsOneWidget);
    expect(find.descendant(of: header, matching: find.text(appName)),
        findsOneWidget);
    expect(tester.takeException(), isNull);

    await mouse.removePointer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Body'));
    expect(bodyTaps, 1);
  }, skip: Platform.isMacOS);

  testWidgets('window controls have tooltips and accept keyboard activation',
      (tester) async {
    await tester.pumpWidget(_testWindow());
    await tester.pumpAndSettle();
    for (final label in [
      'Закрепить окно',
      'Свернуть окно',
      'Развернуть окно',
      MaterialLocalizations.of(tester.element(find.byType(WindowHeader)))
          .closeButtonLabel,
    ]) {
      expect(find.byTooltip(label), findsOneWidget);
    }
    Focus.of(tester.element(find.byIcon(Icons.push_pin_outlined)))
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(find.byIcon(Icons.remove))).hasPrimaryFocus,
        isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(calls.where((call) => call.method == 'minimize'), hasLength(1));
    expect(tester.takeException(), isNull);
  }, skip: Platform.isMacOS);

  testWidgets('Linux window exposes side and corner resize handles',
      (tester) async {
    await tester.pumpWidget(_testWindow());
    await tester.pumpAndSettle();

    final frame = tester.getRect(find.byType(DragToResizeArea));
    await tester.dragFrom(
      frame.centerRight - const Offset(2, 0),
      const Offset(36, 0),
    );
    await tester.dragFrom(
      frame.bottomLeft + const Offset(2, -2),
      const Offset(-30, 30),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      calls
          .where((call) => call.method == 'startResizing')
          .map((call) => call.arguments['resizeEdge']),
      ['right', 'bottomLeft'],
    );
    expect(tester.takeException(), isNull);
  }, skip: !Platform.isLinux);
}
