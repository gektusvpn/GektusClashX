import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/fixed.dart';
import 'package:gektusclashx/common/navigation.dart';
import 'package:gektusclashx/common/navigator.dart';
import 'package:gektusclashx/common/theme.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/pages/editor.dart';
import 'package:gektusclashx/pages/home.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/fade_box.dart';
import 'package:gektusclashx/widgets/line_chart.dart';
import 'package:gektusclashx/widgets/list.dart';
import 'package:gektusclashx/widgets/pop_scope.dart';
import 'package:gektusclashx/widgets/tab.dart';

import '../support/news_test_app.dart';

void setViewSize(Size size) {
  globalState.appState = AppState(
    version: 1,
    viewSize: size,
    requests: FixedList(1),
    logs: FixedList(1),
    traffics: FixedList(1),
    totalTraffic: Traffic(),
  );
}

Future<Object?> backGesture(WidgetTester tester, String method,
    {double? progress, bool button = false}) async {
  const codec = StandardMethodCodec();
  final data =
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    codec.encodeMethodCall(MethodCall(
        method,
        progress == null
            ? null
            : {
                'touchOffset':
                    button ? null : <double>[5 + progress * 300, 300],
                'progress': progress,
                'swipeEdge': 0,
              })),
    null,
  );
  return data == null ? null : codec.decodeEnvelope(data);
}

Widget navigationApp(
        GlobalKey<NavigatorState> navigator, TargetPlatform platform) =>
    MaterialApp(
      navigatorKey: navigator,
      theme: ThemeData(
          platform: platform, pageTransitionsTheme: appPageTransitionsTheme),
      home: const Scaffold(body: Text('Home')),
    );

Widget details({Key? key}) => Scaffold(
      key: key,
      appBar: AppBar(title: const Text('Details')),
      body: const TextField(),
    );

void main() {
  testWidgets('chart paints intermediate frames without rebuilding its painter',
      (tester) async {
    Widget chart(List<Point> points, {bool reduce = false}) => MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: LineChart(
            duration: const Duration(milliseconds: 200),
            color: Colors.blue,
            points: points,
          ),
        );
    LineChartPainter painter() => tester
        .widget<CustomPaint>(find.descendant(
            of: find.byType(LineChart), matching: find.byType(CustomPaint)))
        .painter! as LineChartPainter;
    await tester.pumpWidget(chart(const []));
    const samples = [Point(0, 0), Point(1, 1), Point(2, 0)];
    await tester.pumpWidget(chart(samples));
    final initial = painter();
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter(), same(initial));
    expect(initial.progress.value, closeTo(.5, .01));
    await tester.pumpWidget(chart(samples, reduce: true));
    expect(painter().progress.value, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('entering cards finish visibly with and without reduced motion',
      (tester) async {
    for (final reduced in [false, true]) {
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: FadeScaleEnterBox(
          key: ValueKey(reduced),
          child: const SizedBox.square(dimension: 20),
        ),
      ));
      final animation = tester
          .widget<FadeScaleEnterTransition>(
              find.byType(FadeScaleEnterTransition))
          .animation;
      expect(animation.value, reduced ? 1 : 0);
      await tester.pumpAndSettle();
      expect(animation.value, 1);
    }
  });

  for (final reduced in [true, false]) {
    testWidgets('segment selection can reverse, reduced motion $reduced',
        (tester) async {
      var selected = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(
            child: StatefulBuilder(
                builder: (context, update) => CommonTabBar<int>(
                      groupValue: selected,
                      onValueChanged: (value) =>
                          update(() => selected = value!),
                      children: const {0: Text('First'), 1: Text('Second')},
                      thumbColor:
                          Theme.of(context).colorScheme.secondaryContainer,
                    ))),
      ))));
      for (final (label, value) in [('Second', 1), ('First', 0)]) {
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 55));
        expect(selected, value);
        if (reduced) {
          expect(
              tester
                  .widgetList<ScaleTransition>(find.descendant(
                      of: find.byType(CommonTabBar<int>),
                      matching: find.byType(ScaleTransition)))
                  .map((w) => w.scale.value),
              everyElement(1.0));
        }
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  test('settings takes the profiles slot in the primary navigation', () {
    final items = navigation.getItems(hasProxies: true, openLogs: true);
    for (final mode in [
      NavigationItemMode.mobile,
      NavigationItemMode.desktop,
      NavigationItemMode.tv,
    ]) {
      expect(
        items
            .where((item) => item.modes.contains(mode))
            .map((item) => item.label),
        [PageLabel.dashboard, PageLabel.proxies, PageLabel.tools],
      );
    }
    expect(
      items
          .where((item) => item.modes.contains(NavigationItemMode.more))
          .map((item) => item.label),
      containsAll([PageLabel.connections, PageLabel.resources, PageLabel.logs]),
    );
  });

  for (final wide in [false, true]) {
    testWidgets(
        'Android predictive back cancels without losing state and commits (wide: $wide)',
        (tester) async {
      setViewSize(Size(wide ? 1000 : 400, 900));
      final navigator = GlobalKey<NavigatorState>();
      final page = GlobalKey();
      await tester.pumpWidget(navigationApp(navigator, TargetPlatform.android));
      var completed = false;
      final result = BaseNavigator.push<void>(
          tester.element(find.text('Home')), details(key: page));
      unawaited(result.then((_) => completed = true));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Retain this text');
      final original = tester.getRect(find.byKey(page));
      expect(
          await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
      await tester.pump();
      await backGesture(tester, 'updateBackGestureProgress', progress: 0.25);
      await tester.pumpAndSettle();
      expect(navigator.currentState!.userGestureInProgress, isTrue);
      expect(tester.getRect(find.byKey(page)).width, lessThan(original.width));
      await backGesture(tester, 'cancelBackGesture');
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Retain this text'), findsOneWidget);
      expect(tester.getRect(find.byKey(page)), original);
      expect(completed, isFalse);
      expect(navigator.currentState!.userGestureInProgress, isFalse);

      expect(
          await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
      await tester.pump();
      await backGesture(tester, 'updateBackGestureProgress', progress: 0.7);
      await tester.pump();
      await backGesture(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      await result;
      expect(completed, isTrue);
      expect(find.text('Details'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('Android settings support predictive preview, cancel and commit',
      (tester) async {
    initializeNewsTestState();
    setViewSize(const Size(380, 800));
    await tester.pumpWidget(newsTestApp(
        child: const ListItem.open(
      title: Text('Open setting'),
      delegate: OpenDelegate(title: 'Settings detail', widget: TextField()),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open setting'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Pending');
    final field = find.byType(TextField);
    final original = tester.getSize(field);
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
    await tester.pump();
    await backGesture(tester, 'updateBackGestureProgress', progress: 0.4);
    await tester.pumpAndSettle();
    expect(tester.getRect(field).width, lessThan(original.width));
    await backGesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('Pending'), findsOneWidget);
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
    await tester.pump();
    await backGesture(tester, 'updateBackGestureProgress', progress: 0.75);
    await tester.pump();
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.text('Open setting'), findsOneWidget);
    expect(field, findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('Android editor protects a changed title until reverted',
      (tester) async {
    initializeNewsTestState();
    setViewSize(const Size(380, 800));
    await tester.binding.setSurfaceSize(const Size(380, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(newsTestApp(child: const Text('Launcher')));
    final launcher = tester.element(find.text('Launcher'));
    globalState.theme = CommonTheme.of(launcher, 1);
    var prompts = 0;
    unawaited(BaseNavigator.modal<void>(
      launcher,
      EditorPage(
        title: 'Name',
        titleEditable: true,
        content: 'value: 1',
        onPop: (context, title, content) async {
          prompts++;
          return false;
        },
      ),
    ));
    await tester.pumpAndSettle();
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
    await tester.pump();
    await backGesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isFalse);
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.byType(EditorPage), findsOneWidget);
    expect(prompts, 0);
    final title = find.byType(TextField).first;
    await tester.enterText(title, 'New name');
    await tester.pumpAndSettle();
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isFalse);
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(prompts, 1);
    expect(find.text('New name'), findsOneWidget);
    await tester.enterText(title, 'Name');
    await tester.pumpAndSettle();
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
    await tester.pump();
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.byType(EditorPage), findsNothing);
    expect(prompts, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('Android root delegates backgrounding but keeps exit handling',
      (tester) async {
    initializeNewsTestState();
    globalState.appState = globalState.appState.copyWith(version: 35);
    await tester.pumpWidget(
        newsTestApp(child: const HomeBackScope(child: Text('Root'))));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Root'));
    final container = ProviderScope.containerOf(context);
    final route = ModalRoute.of(context)!;
    expect(route.popDisposition, RoutePopDisposition.doNotPop);
    container.read(runTimeProvider.notifier).value = 30;
    await tester.pumpAndSettle();
    expect(route.popDisposition, RoutePopDisposition.bubble);
    container.read(backBlockProvider.notifier).value = true;
    await tester.pumpAndSettle();
    expect(route.popDisposition, RoutePopDisposition.doNotPop);
    container.read(backBlockProvider.notifier).value = false;
    container.read(runTimeProvider.notifier).value = null;
    container
        .read(appSettingProvider.notifier)
        .updateState((s) => s.copyWith(minimizeOnExit: true));
    await tester.pumpAndSettle();
    expect(route.popDisposition, RoutePopDisposition.bubble);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a late confirmation cannot dismiss a different page',
      (tester) async {
    setViewSize(const Size(400, 900));
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(navigationApp(navigator, TargetPlatform.android));
    final confirmation = Completer<bool>();
    var calls = 0;
    unawaited(BaseNavigator.push<void>(
        tester.element(find.text('Home')),
        CommonPopScope(
            onPop: () {
              calls++;
              return confirmation.future;
            },
            child: details())));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(calls, 1);
    unawaited(BaseNavigator.push<void>(tester.element(find.text('Details')),
        const Scaffold(body: Text('New page'))));
    await tester.pumpAndSettle();
    confirmation.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('New page'), findsOneWidget);
  });

  testWidgets('A guarded editor blocks the gesture until it can pop safely',
      (tester) async {
    setViewSize(const Size(400, 900));
    final navigator = GlobalKey<NavigatorState>();
    var canPop = true;
    var confirmationAttempts = 0;
    late StateSetter update;
    await tester.pumpWidget(navigationApp(navigator, TargetPlatform.android));
    final result = BaseNavigator.push<void>(tester.element(find.text('Home')),
        StatefulBuilder(builder: (context, setState) {
      update = setState;
      return CommonPopScope(
        canPop: canPop,
        onPop: () {
          confirmationAttempts++;
          return false;
        },
        child: details(),
      );
    }));
    await tester.pumpAndSettle();
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
    await tester.pump();
    await backGesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    update(() => canPop = false);
    await tester.pumpAndSettle();
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isFalse);
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(confirmationAttempts, 1);
    expect(find.text('Details'), findsOneWidget);
    update(() => canPop = true);
    await tester.pumpAndSettle();
    expect(await backGesture(tester, 'startBackGesture', progress: 0), isTrue);
    await tester.pump();
    await backGesture(tester, 'updateBackGestureProgress', progress: 0.7);
    await tester.pump();
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    await result;
    expect(find.text('Home'), findsOneWidget);
    expect(confirmationAttempts, 1);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
      'Hardware Back still returns without starting a predictive gesture',
      (tester) async {
    setViewSize(const Size(1000, 900));
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(navigationApp(navigator, TargetPlatform.android));
    final result =
        BaseNavigator.push<void>(tester.element(find.text('Home')), details());
    await tester.pumpAndSettle();
    expect(
        await backGesture(tester, 'startBackGesture',
            progress: 0, button: true),
        isFalse);
    expect(navigator.currentState!.userGestureInProgress, isFalse);
    await backGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    await result;
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final platform in [
    TargetPlatform.linux,
    TargetPlatform.windows,
    TargetPlatform.macOS
  ]) {
    testWidgets('App-bar Back still pops the desktop route on $platform',
        (tester) async {
      setViewSize(const Size(1000, 900));
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(navigationApp(navigator, platform));
      final result = BaseNavigator.push<void>(
          tester.element(find.text('Home')), details());
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await result;
      expect(find.text('Home'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isFalse);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(platform));
  }
}
