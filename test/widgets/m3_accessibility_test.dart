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
    final font = FontLoader('GoogleSansFlex')
      ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'));
    await tester.runAsync(font.load);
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

}
