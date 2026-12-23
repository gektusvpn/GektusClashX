import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart'
    show kSecondaryMouseButton, PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/color.dart';
import 'package:gektusclashx/common/constant.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/manager/theme_manager.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/card.dart';
import 'package:gektusclashx/views/proxies/common.dart';
import 'package:gektusclashx/widgets/card.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/service_logo.dart';

import '../support/news_test_app.dart';

class _TestController extends AppController {
  _TestController(super.context, super.ref);

  final selections = <String>[];

  @override
  void updateViewSize(Size size) {}

  @override
  Future<void> changeProxy(String groupName, String proxyName) async {
    selections.add(proxyName);
  }
}

void main() {
  setUpAll(() async {
    final font = FontLoader('GoogleSansFlex')
      ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'));
    await font.load();
  });
  setUp(initializeNewsTestState);

  testWidgets('ThemeManager preserves the inherited system text scaler',
      (tester) async {
    final scale = ValueNotifier<TextScaler>(const TextScaler.linear(2));
    addTearDown(scale.dispose);
    const sample = Text('Read at the requested size');
    await tester.pumpWidget(newsTestApp(
      child: Consumer(builder: (context, ref, _) {
        globalState.appController = _TestController(context, ref);
        return ValueListenableBuilder<TextScaler>(
          valueListenable: scale,
          builder: (context, scaler, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: const ThemeManager(child: sample),
          ),
        );
      }),
    ));

    final context = tester.element(find.byWidget(sample));
    expect(MediaQuery.textScalerOf(context).scale(14), 28);
    final large = globalState.measure.labelSmallHeight;
    scale.value = TextScaler.noScaling;
    await tester.pumpAndSettle();
    expect(MediaQuery.textScalerOf(context).scale(14), 14);
    expect(globalState.measure.labelSmallHeight, lessThan(large));
  });

  testWidgets('provider branding defaults to a squircle above the name',
      (tester) async {
    const name = 'Демонстрационный профиль';
    await tester.pumpWidget(newsTestApp(
      withNews: false,
      extraHeaders: const {
        'gektusclashx-servicename': name,
        'gektusclashx-servicelogo-shape': 'unknown',
      },
    ));
    await tester.pumpAndSettle();

    final logo = find.byType(ServiceLogoImage);
    final label = find.text(name);
    expect(tester.getRect(label).top, greaterThan(tester.getRect(logo).bottom));
    final clip = tester.widget<ClipPath>(
      find.ancestor(of: logo, matching: find.byType(ClipPath)).first,
    );
    expect((clip.clipper! as ShapeBorderClipper).shape,
        isA<RoundedSuperellipseBorder>());
    expect(tester.widget<Text>(label).style?.fontStyle, FontStyle.normal);
  });

  testWidgets('a provider can choose a row, a circle and a slanted title',
      (tester) async {
    const name = 'Длинное название сервиса с удобной подпиской';
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(newsTestApp(
      withNews: false,
      textScaler: const TextScaler.linear(2),
      extraHeaders: const {
        'gektusclashx-servicename': name,
        'gektusclashx-servicelogo-shape': 'Circle',
        'gektusclashx-servicelogo-direction': ' Row ',
        'gektusclashx-servicename-style': 'slanted',
      },
    ));
    await tester.pumpAndSettle();

    final logo = find.byType(ServiceLogoImage);
    final label = find.text(name);
    expect(tester.getRect(label).left, greaterThan(tester.getRect(logo).right));
    final clip = tester.widget<ClipPath>(
      find.ancestor(of: logo, matching: find.byType(ClipPath)).first,
    );
    expect((clip.clipper! as ShapeBorderClipper).shape, isA<CircleBorder>());
    expect(tester.widget<Text>(label).style?.fontStyle, FontStyle.italic);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short slanted wordmark fills the height beside the logo',
      (tester) async {
    const name = 'Gektus VPN';
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(newsTestApp(
      withNews: false,
      extraHeaders: const {
        'gektusclashx-servicename': name,
        'gektusclashx-servicelogo-shape': 'slanted',
        'gektusclashx-servicelogo-direction': 'row',
        'gektusclashx-servicename-style': 'slanted',
      },
    ));
    await tester.pumpAndSettle();

    final logo = find.byType(ServiceLogoImage);
    final title = find.text(name);
    final fitted = find.ancestor(of: title, matching: find.byType(FittedBox));
    expect(tester.widget<Text>(title).style?.fontFamily, 'GoogleSansFlex');
    expect(tester.widget<FittedBox>(fitted).fit, BoxFit.fill);
    expect(tester.getSize(fitted).height, tester.getSize(logo).height);
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    test('delay roles meet text contrast on card surfaces ($brightness)', () {
      final colors = ColorScheme.fromSeed(
        seedColor: const Color(defaultPrimaryColor),
        brightness: brightness,
      );
      for (final background in [
        colors.surfaceContainerLow,
        colors.secondaryContainer
      ]) {
        for (final delay in [50, 700, -1]) {
          final a = colors.proxyDelayColor(delay).computeLuminance();
          final b = background.computeLuminance();
          expect((math.max(a, b) + .05) / (math.min(a, b) + .05),
              greaterThanOrEqualTo(4.5));
        }
      }
    });
  }

  testWidgets('a timeout is read-only status with no hover tooltip',
      (tester) async {
    final delay = StateProvider<int?>((_) => 50);
    await tester.pumpWidget(newsTestApp(
      overrides: [
        getDelayProvider(proxyName: 'Demo')
            .overrideWith((ref) => ref.watch(delay)),
      ],
      child: Consumer(builder: (context, ref, _) {
        globalState.appController = _TestController(context, ref);
        return const ThemeManager(
          child: Center(
            child: SizedBox(
              width: 280,
              child: ProxyCard(
                groupName: 'Group',
                proxy: Proxy(name: 'Demo', type: 'Direct'),
                testUrl: null,
                groupType: GroupType.Selector,
                type: ProxyCardType.oneline,
              ),
            ),
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final selection = find.text('Demo', findRichText: true);
    final selectionFocus = Focus.of(tester.element(selection))..requestFocus();
    await tester.pump();
    expect(find.text('50\u00a0мс'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(selection));
    container.read(delay.notifier).state = 0;
    await tester.pumpAndSettle();
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    expect(find.byIcon(Icons.speed_rounded), findsNothing);
    container.read(delay.notifier).state = -1;
    await tester.pumpAndSettle();
    final status = find.text('т/а');
    expect(status, findsOneWidget);
    expect(tester.widget<Text>(status).semanticsLabel, 'Таймаут');
    expect(selectionFocus.hasPrimaryFocus, isTrue);

    final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await pointer.addPointer();
    await pointer.moveTo(tester.getCenter(status));
    await tester.pumpAndSettle();
    expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.click);
    expect(find.text('Таймаут'), findsNothing);
    expect(find.text('Проверить задержку'), findsNothing);
    await pointer.removePointer();
    expect(tester.takeException(), isNull);
  });

  testWidgets('proxy menu prefers the right and flips at the window edge',
      (tester) async {
    const proxy = Proxy(name: 'Demo', type: 'Direct');
    await tester.pumpWidget(newsTestApp(
      overrides: [
        getDelayProvider(proxyName: proxy.name).overrideWith((_) => null)
      ],
      child: const ThemeManager(
          child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                  width: 420,
                  child: ProxyCard(
                      groupName: 'Servers',
                      proxy: proxy,
                      testUrl: null,
                      groupType: GroupType.Selector,
                      type: ProxyCardType.min)))),
    ));
    await tester.pumpAndSettle();
    for (final x in [440.0, 775.0]) {
      await tester.tapAt(Offset(x, 300),
          kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      expect(find.text('Demo', findRichText: true), findsNWidgets(2));
      final button = find.byType(MenuItemButton);
      final card = tester.widget<CommonCard>(find.byType(CommonCard));
      expect(card.menuOpen, isTrue);
      expect(card.isSelected, isFalse);
      final colors = Theme.of(tester.element(button)).colorScheme;
      final panel =
          find.ancestor(of: button, matching: find.byType(Material)).first;
      expect(tester.widget<Material>(panel).color, colors.tertiaryContainer);
      expect(
          tester
              .widget<MenuItemButton>(button)
              .style!
              .overlayColor!
              .resolve({WidgetState.hovered}),
          colors.onTertiaryContainer.withValues(alpha: 0.08));
      final rect = tester.getRect(button);
      if (x == 440) {
        expect(rect.left, greaterThan(x));
      } else {
        expect(rect.right, lessThan(x));
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(MenuItemButton), findsNothing);
      expect(
          tester.widget<CommonCard>(find.byType(CommonCard)).menuOpen, isFalse);
    }
  });

  testWidgets('secondary click, long press and keyboard open proxy actions',
      (tester) async {
    const proxy = Proxy(name: 'Demo', type: 'Direct');
    final latency = StateProvider<int?>((_) => 118);
    late _TestController controller;
    var checks = 0;
    final pending = Completer<void>();
    await tester.pumpWidget(newsTestApp(
      overrides: [
        getDelayProvider(proxyName: proxy.name)
            .overrideWith((ref) => ref.watch(latency)),
      ],
      child: Consumer(builder: (context, ref, _) {
        controller = _TestController(context, ref);
        globalState.appController = controller;
        return ThemeManager(
          child: Center(
            child: SizedBox(
              width: 220,
              child: ProxyCard(
                groupName: 'Servers',
                proxy: proxy,
                testUrl: null,
                groupType: GroupType.Selector,
                type: ProxyCardType.min,
                testDelay: (item, _) {
                  expect(item, proxy);
                  checks++;
                  return pending.future;
                },
              ),
            ),
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final result = find.text('118\u00a0мс');
    await tester.tap(result);
    expect(controller.selections, ['Demo']);
    expect(checks, 0);

    final name = find.text('Demo', findRichText: true);
    await tester.tap(name,
        kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    final action = find.text('Проверить задержку');
    expect(action, findsOneWidget);
    expect(controller.selections, ['Demo']);

    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(checks, 1);
    expect(find.byType(ExpressiveLoadingIndicator), findsOneWidget);
    expect(result, findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    expect(result, findsOneWidget);

    await tester.longPress(find.text('Direct', findRichText: true));
    await tester.pumpAndSettle();
    expect(action, findsOneWidget);
    expect(controller.selections, ['Demo']);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(action, findsNothing);

    Focus.of(tester.element(name)).requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(action, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(name)).hasPrimaryFocus, isTrue);
    expect(checks, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'short proxy titles leave two lines for the target and the menu reveals full labels',
      (tester) async {
    const proxy = Proxy(
        name: 'EU', type: 'Direct', serverDescription: 'Deutschland Test');
    await tester.pumpWidget(newsTestApp(
      overrides: [
        getDelayProvider(proxyName: proxy.name).overrideWith((ref) => 27),
      ],
      child: Consumer(builder: (context, ref, _) {
        globalState.appController = _TestController(context, ref);
        return const ThemeManager(
            child: Center(
                child: SizedBox(
                    width: 212,
                    child: ProxyCard(
                        groupName: 'Servers',
                        proxy: proxy,
                        testUrl: null,
                        groupType: GroupType.Selector,
                        type: ProxyCardType.shrink))));
      }),
    ));
    await tester.pumpAndSettle();
    final text = find.text(proxy.serverDescription!, findRichText: true);
    final paragraph = tester.renderObject<RenderParagraph>(text);
    expect(paragraph.maxLines, 2);
    expect(paragraph.didExceedMaxLines, isFalse);
    await tester.longPress(text);
    await tester.pumpAndSettle();
    expect(text, findsNWidgets(2));
    expect(tester.renderObject<RenderParagraph>(text.last).maxLines, isNull);
    expect(
        tester
            .renderObject<RenderParagraph>(
                find.text('EU', findRichText: true).last)
            .maxLines,
        isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'minimum card keeps latency visible and exposes unabridged text on right click',
      (tester) async {
    const proxy = Proxy(
        name: '🇪🇺 EU West · Frankfurt (Germany) 05',
        type: 'Direct',
        serverDescription: '🇩🇪 Германия | Резервный сервер');
    await tester.pumpWidget(newsTestApp(
      overrides: [
        getDelayProvider(proxyName: proxy.name).overrideWith((ref) => 27)
      ],
      child: const ThemeManager(
          child: Center(
              child: SizedBox(
                  width: 188,
                  child: ProxyCard(
                      groupName: 'Servers',
                      proxy: proxy,
                      testUrl: null,
                      groupType: GroupType.Selector,
                      type: ProxyCardType.min)))),
    ));
    await tester.pumpAndSettle();
    final name = find.text(proxy.name, findRichText: true);
    final description = find.text(proxy.serverDescription!, findRichText: true);
    final delay = find.text('27\u00a0мс');
    for (final text in [name, description]) {
      expect(
          tester.renderObject<RenderParagraph>(text).didExceedMaxLines, isTrue);
    }
    expect(
        tester.renderObject<RenderParagraph>(delay).didExceedMaxLines, isFalse);
    expect(tester.getTopRight(description).dx,
        lessThan(tester.getTopLeft(delay).dx));
    await tester.tap(name,
        kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    for (final text in [name, description]) {
      expect(text, findsNWidgets(2));
      expect(tester.renderObject<RenderParagraph>(text.last).didExceedMaxLines,
          isFalse);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('only a committed touch swipe starts a single latency check',
      (tester) async {
    globalState.appState = globalState.appState.copyWith(
      viewSize: const Size(390, 800),
    );
    late _TestController controller;
    var checks = 0;
    await tester.pumpWidget(newsTestApp(
      child: Consumer(builder: (context, ref, _) {
        controller = _TestController(context, ref);
        globalState.appController = controller;
        return ThemeManager(
          child: Center(
            child: SizedBox(
              width: 220,
              child: ProxyCard(
                groupName: 'Servers',
                proxy: const Proxy(name: 'Demo', type: 'Direct'),
                testUrl: null,
                groupType: GroupType.Selector,
                type: ProxyCardType.min,
                testDelay: (_, __) async {
                  checks++;
                },
              ),
            ),
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    final card = find.byType(ProxyCard);
    await tester.drag(card, const Offset(30, 0));
    await tester.pumpAndSettle();
    await tester.drag(card, const Offset(-80, 0));
    await tester.pumpAndSettle();
    await tester.drag(card, const Offset(80, 0), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(checks, 0);

    final gesture = await tester.startGesture(tester.getCenter(card));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(35, 0));
    await tester.pump();
    expect(find.byIcon(Icons.speed_rounded), findsOneWidget);
    expect(checks, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(checks, 1);
    expect(find.byIcon(Icons.speed_rounded), findsNothing);
    expect(controller.selections, isEmpty);
    expect(card, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final type in [
    ProxyCardType.min,
    ProxyCardType.shrink,
    ProxyCardType.expand,
  ]) {
    testWidgets('single latency slot leaves room for the description ($type)',
        (tester) async {
      const proxy = Proxy(
        name: '📶 LTE',
        type: 'Direct',
        serverDescription: 'LTE-19580-01',
      );
      final latency = StateProvider<int?>((_) => 118);
      final scale = ValueNotifier<double>(1);
      addTearDown(scale.dispose);
      await tester.pumpWidget(newsTestApp(
        overrides: [
          getDelayProvider(proxyName: proxy.name)
              .overrideWith((ref) => ref.watch(latency)),
        ],
        child: Consumer(builder: (context, ref, _) {
          globalState.appController = _TestController(context, ref);
          return ValueListenableBuilder<double>(
            valueListenable: scale,
            builder: (context, value, _) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(value)),
              child: ThemeManager(
                child: Center(
                  child: Builder(
                    builder: (_) => SizedBox(
                      width: value == 1 ? 220 : 176,
                      height: getItemHeight(type),
                      child: ProxyCard(
                        groupName: 'Servers',
                        proxy: proxy,
                        testUrl: null,
                        groupType: GroupType.Selector,
                        type: type,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ));
      await tester.pumpAndSettle();
      final description =
          find.text(proxy.serverDescription!, findRichText: true);
      final result = find.text('118\u00a0мс');
      expect(
          tester.renderObject<RenderParagraph>(description).didExceedMaxLines,
          isFalse);
      expect(tester.getTopRight(description).dx,
          lessThan(tester.getTopLeft(result).dx));
      // Compare the painted lines, even if the labels have taller layout boxes.
      double lastLineBottom(Finder finder) {
        final paragraph = tester.renderObject<RenderParagraph>(finder);
        final boxes = paragraph.getBoxesForSelection(TextSelection(
            baseOffset: 0, extentOffset: paragraph.text.toPlainText().length));
        return paragraph.localToGlobal(Offset(0, boxes.last.bottom)).dy;
      }

      expect(lastLineBottom(result), closeTo(lastLineBottom(description), 3));

      expect(
          tester.getTopLeft(result).dy,
          greaterThan(
              tester.getTopLeft(find.text(proxy.name, findRichText: true)).dy));
      final container = ProviderScope.containerOf(tester.element(description));
      container.read(latency.notifier).state = null;
      await tester.pumpAndSettle();
      expect(result, findsNothing);
      expect(find.byIcon(Icons.speed_rounded), findsNothing);

      scale.value = 2;
      container.read(latency.notifier).state = 118;
      await tester.pumpAndSettle();
      expect(tester.renderObject<RenderParagraph>(result).didExceedMaxLines,
          isFalse);
      expect(tester.getTopRight(description).dx,
          lessThan(tester.getTopLeft(result).dx));
      expect(find.byTooltip(proxy.serverDescription!), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
