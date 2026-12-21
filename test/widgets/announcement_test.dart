import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/announcement.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/views/dashboard/widgets/announce_widget.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';

import '../support/news_test_app.dart';

const key = 'gektusclashx-announce';
const headers = {
  key: 'Читайте **итоги** на [сайте](example.org/2026) или *тут* t.me/test.',
  '$key-title': '🌍 Твои путешествия',
  '$key-button': 'Как прошёл мой год?',
  '$key-button-url': 'example.org/review',
  '$key-color': 'tertiary',
  'announce': 'Legacy notice',
};

String encode(String s) => 'base64:${base64.encode(utf8.encode(s))}';

void main() {
  setUp(initializeNewsTestState);

  test('aurora requires an explicit opt-in on a new announcement', () {
    expect(Announcement.fromHeaders(headers)!.aurora, isFalse);
    for (final value in ['true', 'off', 'unknown']) {
      expect(
          Announcement.fromHeaders({...headers, '$key-animation': value})!
              .aurora,
          isFalse);
    }
    expect(
        Announcement.fromHeaders({
          'announce': 'Legacy',
          '$key-animation': 'aurora',
        })!
            .aurora,
        isFalse);
    expect(
        Announcement.fromHeaders({
          ...headers,
          '$key-animation': ' Aurora ',
        })!
            .aurora,
        isTrue);
  });

  final animated =
      Announcement.fromHeaders({...headers, '$key-animation': 'aurora'})!;

  testWidgets('aurora loops every 12 seconds without restarting on rebuild',
      (tester) async {
    Widget card() => newsTestApp(child: AnnouncementCard(data: animated));
    await tester.pumpWidget(card());
    await tester.pump();
    final initial = await _background(tester);
    await tester.pump(const Duration(seconds: 6));
    expect(await _background(tester), isNot(equals(initial)));
    await tester.pumpWidget(card());
    await tester.pump(const Duration(seconds: 6));
    expect(await _background(tester), equals(initial));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('aurora freezes on inactive tabs and in the background',
      (tester) async {
    Widget app({required bool active}) => newsTestApp(
        child: TickerMode(
            enabled: active, child: AnnouncementCard(data: animated)));
    await tester.pumpWidget(app(active: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final before = await _background(tester);
    await tester.pumpWidget(app(active: false));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(app(active: true));
    await tester.pump();
    expect(await _background(tester), equals(before));
    expect(tester.binding.hasScheduledFrame, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.binding.hasScheduledFrame, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(await _background(tester), equals(before));
    await tester.pump(const Duration(seconds: 1));
    expect(await _background(tester), isNot(equals(before)));
  });

  for (final slivers in [false, true]) {
    testWidgets('aurora pauses outside the viewport (slivers: $slivers)',
        (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final card = AnnouncementCard(data: animated);
      const spacer = SizedBox(height: 900);
      await tester.pumpWidget(newsTestApp(
          child: slivers
              ? CustomScrollView(controller: controller, slivers: [
                  SliverToBoxAdapter(child: card),
                  const SliverToBoxAdapter(child: spacer),
                ])
              : SingleChildScrollView(
                  controller: controller,
                  child: Column(children: [card, spacer]))));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      final before = await _background(tester);
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
      await tester.pumpAndSettle(const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate, const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 5));
      expect(tester.binding.hasScheduledFrame, isFalse);
      controller.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isTrue);
      expect(await _background(tester), equals(before));
    });
  }

  testWidgets('aurora respects motion and contrast changes and keeps actions',
      (tester) async {
    final links = <Uri>[];
    Widget card({bool reduced = false, bool highContrast = false}) =>
        newsTestApp(
          child: MediaQuery(
            data: MediaQueryData(
                disableAnimations: reduced, highContrast: highContrast),
            child: AnnouncementCard(
              onOpen: links.add,
              data: Announcement.fromHeaders(
                  {...headers, '$key-animation': 'aurora'})!,
            ),
          ),
        );
    await tester.pumpWidget(card());
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('t.me/test', findRichText: true));
    await tester.tap(find.byType(FilledButton));
    expect(links.map((u) => u.host), ['t.me', 'example.org']);
    await tester.pumpWidget(card(reduced: true));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(card(highContrast: true));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('provider text, feature switch and legacy fallback', () {
    final card = Announcement.fromHeaders({
      ...headers,
      key: encode('Строка 1\nСтрока 2'),
      '$key-title': encode('🌍 Заголовок'),
      '$key-button': encode('Открыть'),
    })!;
    expect(card.title, '🌍 Заголовок');
    expect(card.text, 'Строка 1\nСтрока 2');
    expect(card.button?.label, 'Открыть');
    expect(card.button?.url.toString(), 'https://example.org/review');
    expect(
        Announcement.fromHeaders({...headers, '$key-show': ' FALSE '}), isNull);
    expect(Announcement.fromHeaders({'announce': encode('Привет')})?.text,
        'Привет');
    for (final body in ['  ', 'base64:???']) {
      final legacy = Announcement.fromHeaders({...headers, key: body})!;
      expect(legacy.text, 'Legacy notice');
      expect(legacy.button, isNull);
      expect(legacy.title, isNull);
    }
  });

  test('inline links retain punctuation, labels, emoji and emphasis', () {
    final runs = announcementRuns(
            '**Bold** *italic* _also_ [**👋 сюда**](t.me/demo) '
            'example.org, https://example.org/a?foo=1&b=2! (www.example.com/abc).')
        .toList();
    expect(runs.first.bold, isTrue);
    expect(runs.where((r) => r.italic).map((r) => r.text), ['italic', 'also']);
    final links = runs.where((r) => r.url != null);
    expect(links.first.text, '👋 сюда');
    expect(links.first.bold, isTrue);
    expect(links.map((r) => r.url.toString()), [
      'https://t.me/demo',
      'https://example.org',
      'https://example.org/a?foo=1&b=2',
      'https://www.example.com/abc',
    ]);
    expect(
        runs.map((r) => r.text).join(), endsWith('! (www.example.com/abc).'));
  });

  test('unusable destinations never become actions', () {
    for (final url in [
      'javascript:alert',
      'ftp://example.org',
      'file:///etc/test',
      'https://login@example.org',
      'https://',
      '//example.org',
      'a b.com',
      'x.test:99999'
    ]) {
      expect(
          Announcement.fromHeaders({...headers, '$key-button-url': url})
              ?.button,
          isNull,
          reason: url);
      expect(announcementRuns('[click]($url)').where((r) => r.url != null),
          isEmpty,
          reason: url);
    }
    expect(
        announcementRuns('support@example.org or ftp://example.org')
            .any((r) => r.url != null),
        isFalse);
  });

  for (final mode in [ViewMode.mobile, ViewMode.desktop, ViewMode.laptop]) {
    testWidgets('one announcement on the dashboard in $mode', (tester) async {
      await tester.pumpWidget(newsTestApp(
          withNews: false,
          extraHeaders: headers,
          child: HeroConnect(viewMode: mode)));
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementCard), findsOneWidget);
      expect(find.text('Legacy notice', findRichText: true), findsNothing);
      expect(find.text(headers['$key-title']!, findRichText: true),
          findsOneWidget);
    });
  }

  testWidgets('TV uses the same announcement and visibility switch',
      (tester) async {
    await tester.pumpWidget(
        newsTestApp(tv: true, withNews: false, extraHeaders: headers));
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester
        .pumpWidget(newsTestApp(tv: true, withNews: false, extraHeaders: {
      ...headers,
      '$key-show': 'false',
    }));
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementCard), findsNothing);
  });

  testWidgets('inline links and CTA are separate keyboard and pointer targets',
      (tester) async {
    final links = <Uri>[];
    await tester.pumpWidget(newsTestApp(
        child: AnnouncementCard(
            data: Announcement.fromHeaders(headers)!, onOpen: links.add)));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('t.me/test', findRichText: true));
    await tester.tap(find.byType(FilledButton));
    expect(links.map((e) => e.toString()), [
      'https://example.org/2026',
      'https://t.me/test',
      'https://example.org/review'
    ]);
  });

  for (final brightness in Brightness.values) {
    testWidgets('harmonized color and long text in $brightness',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 680);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final card = Announcement.fromHeaders({
        ...headers,
        key:
            '**Ваши итоги** https://example.org/very/long/path/with/a-long-word-here',
        '$key-color': '#fc9322',
        '$key-button': 'Посмотреть мои персональные итоги года'
      })!;
      await tester.pumpWidget(newsTestApp(
          brightness: brightness,
          textScaler: const TextScaler.linear(2),
          child: SingleChildScrollView(child: AnnouncementCard(data: card))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final bg = tester
          .widget<Material>(find
              .descendant(
                  of: find.byType(AnnouncementCard),
                  matching: find.byType(Material))
              .first)
          .color!;
      final body = tester.widget<Text>(find
          .descendant(
              of: find.byType(AnnouncementCard), matching: find.byType(Text))
          .first);
      final textL = body.style!.color!.computeLuminance() + 0.05;
      final bgL = bg.computeLuminance() + 0.05;
      expect(
          textL > bgL ? textL / bgL : bgL / textL, greaterThanOrEqualTo(4.5));
    });
  }
}

Future<Uint8List> _background(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find
      .descendant(
          of: find.byType(AnnouncementCard),
          matching: find.byType(RepaintBoundary))
      .first);
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: .1);
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
          .buffer
          .asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}
