import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/services/news/feed.dart';
import 'package:gektusclashx/services/news/repository.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';
import 'package:gektusclashx/views/news/news.dart';
import 'package:gektusclashx/widgets/scroll.dart';
import 'package:gektusclashx/widgets/text.dart';
import 'package:gektusclashx/widgets/tv_navigation_drawer.dart';

import '../fixtures/news_feed.dart';
import '../support/news_test_app.dart';

void main() {
  setUp(initializeNewsTestState);

  testWidgets(
      'an explicit scrollbar suppresses the automatic desktop scrollbar',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CommonScrollBar(
      controller: controller,
      child: ListView.builder(
        controller: controller,
        itemCount: 60,
        itemBuilder: (context, i) => ListTile(title: Text('Row $i')),
      ),
    ))));
    expect(find.byType(Scrollbar), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets(
      'desktop feed uses two columns and returns from the reader with Escape',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    const page = NewsPage(url: 'https://news.example/feed');
    await tester.pumpWidget(newsTestApp(child: page));
    await tester.pumpAndSettle();
    final action = find.text('Читать');
    expect(action, findsNWidgets(2));
    expect(tester.getCenter(action.last).dx - tester.getCenter(action.first).dx,
        greaterThan(400));
    expect(tester.getCenter(action.first).dy, tester.getCenter(action.last).dy);
    await tester.tap(action.first);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.getSize(find.byType(NewsArticleView)).width,
        lessThanOrEqualTo(720));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(NewsArticleView), findsNothing);
    await tester.pumpWidget(
        newsTestApp(child: page, textScaler: const TextScaler.linear(1.6)));
    await tester.pumpAndSettle();
    expect(tester.getCenter(action.last).dx, tester.getCenter(action.first).dx);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paired news covers stay at 2:1 with aligned footers',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1040, 800);
    addTearDown(tester.view.reset);
    const url = 'https://news.example/feed';
    final repository = _PendingNewsRepository();
    await tester.pumpWidget(newsTestApp(
        brightness: Brightness.light,
        repository: repository,
        child: const NewsPage(url: url)));
    repository.result.complete(NewsFeedResult(NewsFeed.parse(
        sampleNewsFeed.replaceAll('<item>',
            '<item><enclosure type="image/png" url="https://news.example/cover.png"/>'),
        Uri.parse(url))));
    await tester.pumpAndSettle();
    final covers = find.byType(NewsCover);
    expect(covers, findsNWidgets(2));
    for (final cover in [covers.first, covers.last]) {
      expect(tester.widget<NewsCover>(cover).fit, BoxFit.contain);
      expect(tester.getSize(cover).aspectRatio, 2);
    }
    final action = find.text('Читать');
    expect(tester.getCenter(action.first).dy, tester.getCenter(action.last).dy);
    expect(tester.takeException(), isNull);
  });

  for (final tv in [false, true]) {
    testWidgets('dashboard card content has consistent padding (TV: $tv)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 64);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(newsTestApp(tv: tv, extraHeaders: {
        'gektusclashx-channel-url': 'https://example.com/channel',
      }));
      await tester.pumpAndSettle();
      const inset = 16.0;
      if (tv) {
        expect(find.text('Ссылки'), findsNothing);
        expect(find.text('Канал'), findsOneWidget);
        expect(tester.getTopLeft(find.text('Канал')).dy,
            greaterThan(tester.getBottomLeft(find.text('Обновить')).dy));
      }
      for (final title in ['Подписка', if (!tv) 'Ссылки']) {
        final container = find
            .ancestor(
                of: find.text(title),
                matching: find.byWidgetPredicate((widget) =>
                    widget is Container && widget.decoration is BoxDecoration))
            .first;
        final isSheet = !tv && title == 'Ссылки';
        if (title == 'Подписка') {
          // The bottom inset includes the button's transparent touch padding.
          final update = find
              .ancestor(
                  of: find.text('Обновить'), matching: find.byType(Material))
              .first;
          final padding = tester
              .widget<Container>(container)
              .padding!
              .resolve(TextDirection.ltr);
          expect(
              [padding.left, padding.top, padding.right], everyElement(inset));
          expect(
              tester.getRect(container).bottom - tester.getRect(update).bottom,
              inset);
          continue;
        }
        expect(
            tester.widget<Container>(container).padding,
            isSheet
                ? const EdgeInsets.fromLTRB(16, 28, 16, 80)
                : const EdgeInsets.all(inset));
        if (isSheet) {
          final scroll = find.byKey(const PageStorageKey('dashboard-scroll'));
          final sheetRect = tester.getRect(container);
          final scrollRect = tester.getRect(scroll);
          expect(sheetRect.left, scrollRect.left);
          expect(sheetRect.right, scrollRect.right);
          expect(sheetRect.bottom, scrollRect.bottom);
          final feedButton = find.ancestor(
              of: find.text('Все новости'),
              matching: find.byType(FilledButton));
          expect(sheetRect.top - tester.getRect(feedButton).bottom, 20);
        }
      }
      if (!tv) {
        final linksTitle = find.text('Ссылки');
        final titleStyle = tester.widget<Text>(linksTitle).style!;
        expect(
            titleStyle.fontSize,
            Theme.of(tester.element(linksTitle))
                .textTheme
                .titleLarge!
                .fontSize);
        expect(titleStyle.fontWeight, FontWeight.w400);
        final linkRow = find
            .ancestor(of: find.text('Канал'), matching: find.byType(Material))
            .first;
        expect(tester.getRect(linkRow).top - tester.getRect(linksTitle).bottom,
            20);
      }
      expect(
          tester
              .widget<Padding>(find
                  .ancestor(
                      of: find.text('Канал'), matching: find.byType(Padding))
                  .first)
              .padding,
          tv
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
              : const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10));
      final newsTitle = find.byWidgetPredicate((widget) =>
          widget is EmojiText &&
          widget.text == 'Обновление сервиса: больше удобства каждый день');
      final titlePadding = tester.widgetList<Padding>(
          find.ancestor(of: newsTitle, matching: find.byType(Padding)));
      expect(
          titlePadding.any((padding) =>
              padding.padding ==
              EdgeInsets.symmetric(horizontal: tv ? 20 : inset, vertical: 12)),
          isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('news and subscription actions use theme colors ($brightness)',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(newsTestApp(
          brightness: brightness,
          subscriptionUrl: 'https://example.com/subscription',
          extraHeaders: {
            'gektusclashx-channel-url': 'https://example.com/channel'
          }));
      await tester.pumpAndSettle();
      final colors =
          Theme.of(tester.element(find.byType(NewsCard))).colorScheme;
      final card = tester.widget<Card>(find
          .descendant(of: find.byType(NewsCard), matching: find.byType(Card))
          .first);
      expect((card.shape! as OutlinedBorder).side, BorderSide.none);
      expect(card.color, colors.surfaceContainer);
      final subscriptionCard = tester.widget<Container>(find
          .ancestor(
            of: find.text('Подписка'),
            matching: find.byWidgetPredicate((widget) =>
                widget is Container && widget.decoration is BoxDecoration),
          )
          .first);
      expect((subscriptionCard.decoration! as BoxDecoration).color,
          colors.surfaceContainerHigh);
      expect((subscriptionCard.decoration! as BoxDecoration).borderRadius,
          BorderRadius.circular(20));
      for (final label in ['Копировать ссылку', 'Обновить', 'Все новости']) {
        final isNewsAction = label == 'Все новости';
        final button = label == 'Копировать ссылку'
            ? find.descendant(
                of: find.byTooltip(label), matching: find.byType(FilledButton))
            : find.ancestor(
                of: find.text(label), matching: find.byType(FilledButton));
        final material = tester.widget<Material>(
            find.descendant(of: button, matching: find.byType(Material)));
        expect((material.shape! as OutlinedBorder).side, BorderSide.none);
        expect(
            material.color,
            isNewsAction
                ? colors.secondaryContainer
                : colors.surfaceContainerHighest);
        expect(
            material.textStyle!.color,
            isNewsAction
                ? colors.onSecondaryContainer
                : colors.onSurfaceVariant);
      }
      final links = tester.widget<Container>(find
          .ancestor(
              of: find.text('Ссылки'),
              matching: find.byWidgetPredicate((widget) =>
                  widget is Container && widget.decoration is BoxDecoration))
          .first);
      expect((links.decoration! as BoxDecoration).borderRadius,
          const BorderRadius.vertical(top: Radius.circular(28)));
      expect((links.decoration! as BoxDecoration).color, card.color);
      final linkRow = tester.widget<Material>(find
          .ancestor(of: find.text('Канал'), matching: find.byType(Material))
          .first);
      expect(
          linkRow.color,
          brightness == Brightness.dark
              ? colors.surfaceContainerHigh
              : colors.surfaceContainerLowest);
      await tester.ensureVisible(find.text('Все новости'));
      await tester.tap(find.text('Все новости'));
      await tester.pumpAndSettle();
      final feedCards = find.descendant(
          of: find.byType(NewsPage), matching: find.byType(Card));
      expect(feedCards, findsAtLeastNWidgets(2));
      for (final feedCard in tester.widgetList<Card>(feedCards)) {
        final shape = feedCard.shape! as RoundedRectangleBorder;
        expect(shape.side, BorderSide.none);
        expect(shape.borderRadius, BorderRadius.circular(20));
        expect(feedCard.color, colors.surfaceContainerHigh);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('narrow TV news actions return left to the navigation drawer',
      (tester) async {
    tester.view.physicalSize = const Size(700, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(newsTestApp(
        tv: true,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TVNavigationDrawer(
            onSelected: (_) => fail('Unexpected page change'),
            currentIndex: 0,
            labelBuilder: (label) => label.name,
            navigationItems: const [
              NavigationItem(
                  icon: Icon(Icons.home_rounded),
                  label: PageLabel.dashboard,
                  view: SizedBox()),
            ],
          ),
          const Expanded(
              child: TVPageFocus(active: true, child: HeroConnect())),
        ])));
    await tester.pumpAndSettle();
    final headline = find.byWidgetPredicate((widget) =>
        widget is EmojiText &&
        widget.text == 'Обновление сервиса: больше удобства каждый день');
    final feedButton = find.text('Все новости');
    for (final action in [headline, feedButton]) {
      expect(find.ancestor(of: action, matching: find.byType(TVDrawerEdge)),
          findsOneWidget);
      Focus.of(tester.element(action)).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.debugLabel,
          'TV drawer: dashboard');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(Focus.of(tester.element(action)).hasFocus, isTrue);
    }
    tester.view.physicalSize = const Size(1000, 1000);
    await tester.pumpAndSettle();
    for (final action in [headline, feedButton]) {
      expect(find.ancestor(of: action, matching: find.byType(TVDrawerEdge)),
          findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('news feed button preserves the theme focus border',
      (tester) async {
    final colors = ColorScheme.fromSeed(seedColor: Colors.green);
    await tester.pumpWidget(newsTestApp(
        child: Theme(
      data: ThemeData(
          colorScheme: colors,
          filledButtonTheme: FilledButtonThemeData(
            style: ButtonStyle(
                side: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.focused)
                        ? BorderSide(color: colors.primary, width: 2)
                        : null)),
          )),
      child: const SingleChildScrollView(
          child: NewsCard(url: 'https://news.example/feed')),
    )));
    await tester.pumpAndSettle();
    Focus.of(tester.element(find.text('Все новости'))).requestFocus();
    await tester.pumpAndSettle();
    final button = find.ancestor(
        of: find.text('Все новости'), matching: find.byType(FilledButton));
    final material = tester.widget<Material>(
        find.descendant(of: button, matching: find.byType(Material)));
    expect((material.shape! as OutlinedBorder).side,
        BorderSide(color: colors.primary, width: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Home shows news after subscription only with header and removes support card',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(newsTestApp());
    await tester.pumpAndSettle();
    expect(find.byType(NewsCard), findsOneWidget);
    final newsStyle = tester
        .widget<EmojiText>(find.byWidgetPredicate((widget) =>
            widget is EmojiText &&
            widget.text == 'Обновление сервиса: больше удобства каждый день'))
        .style!;
    final theme = Theme.of(tester.element(find.byType(NewsCard)));
    expect(newsStyle.fontSize, theme.textTheme.bodyLarge!.fontSize);
    expect(newsStyle.fontWeight, FontWeight.w500);
    expect(newsStyle.fontFamily, theme.textTheme.bodyLarge!.fontFamily);
    final card = tester.widget<Card>(find
        .descendant(of: find.byType(NewsCard), matching: find.byType(Card))
        .first);
    expect((card.shape! as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(20));
    final cardRect = tester.getRect(find.descendant(
        of: find.byType(NewsCard), matching: find.byType(Card)));
    final feedButton = find.ancestor(
        of: find.text('Все новости'), matching: find.byType(FilledButton));
    final buttonRect = tester.getRect(feedButton);
    expect(buttonRect.top - cardRect.bottom, 6);
    expect(buttonRect.center.dx, closeTo(cardRect.center.dx, 0.1));
    expect(find.descendant(of: feedButton, matching: find.text('2')),
        findsOneWidget);
    expect(tester.getTopLeft(find.text('Подписка')).dy,
        lessThan(tester.getTopLeft(find.byType(NewsCard)).dy));
    expect(find.text('Поддержка'), findsNothing);
    expect(find.text('Приложение для телевизора', findRichText: true),
        findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(newsTestApp(withNews: false));
    await tester.pumpAndSettle();
    expect(find.byType(NewsCard), findsNothing);
  });

  testWidgets(
      'latest opens the article; all news is a separate page with working back navigation',
      (tester) async {
    await tester.pumpWidget(newsTestApp());
    await tester.pumpAndSettle();
    expect(find.text('Читать'), findsNothing);
    final latestCard =
        find.descendant(of: find.byType(NewsCard), matching: find.byType(Card));
    await tester.ensureVisible(latestCard);
    await tester.tap(latestCard);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(NewsArticleView), findsOneWidget);
    final article =
        tester.widget<NewsArticleView>(find.byType(NewsArticleView)).article;
    expect(
        find.descendant(
            of: find.byType(NewsArticleView),
            matching: find.text(article.title, findRichText: true)),
        findsOneWidget);
    expect(find.text('Новости'), findsNothing);
    final html = tester.widget<HtmlWidget>(find.byType(HtmlWidget));
    final bodyStyle =
        Theme.of(tester.element(find.byType(HtmlWidget))).textTheme.bodyLarge!;
    expect(html.textStyle?.fontFamily, bodyStyle.fontFamily);
    expect(html.textStyle?.fontSize, bodyStyle.fontSize);
    expect(find.text('Что изменилось', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.byType(CloseButton), findsOneWidget);
    final heading = tester.widget<EmojiText>(find.descendant(
        of: find.byType(NewsArticleView),
        matching: find.byWidgetPredicate(
            (widget) => widget is EmojiText && widget.text == article.title)));
    expect(
        heading.style!.fontSize,
        Theme.of(tester.element(find.byType(NewsArticleView)))
            .textTheme
            .bodyLarge!
            .fontSize);
    expect(heading.maxLines, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Все новости'));
    await tester.tap(find.text('Все новости'));
    await tester.pumpAndSettle();
    expect(find.text('Приложение для телевизора', findRichText: true),
        findsOneWidget);
    expect(find.byType(NewsPage), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Новости сервиса', findRichText: true), findsOneWidget);
    expect(find.text('Подписаться'), findsOneWidget);
    expect(find.text('@example'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    await tester.ensureVisible(find.text('Читать').first);
    await tester.tap(find.text('Читать').first);
    await tester.pumpAndSettle();
    expect(
        tester.widget<NewsArticleView>(find.byType(NewsArticleView)).article.id,
        'post-2');
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(NewsArticleView), findsNothing);
    expect(find.byType(NewsPage), findsOneWidget);
    await tester.tap(find.byType(BackButtonIcon));
    await tester.pumpAndSettle();
    expect(find.byType(NewsPage), findsNothing);
    expect(find.byType(NewsCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide news preview transforms to the article and back',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(newsTestApp(
      child: const HeroConnect(viewMode: ViewMode.desktop),
    ));
    await tester.pumpAndSettle();
    final preview =
        find.descendant(of: find.byType(NewsCard), matching: find.byType(Card));
    await tester.tap(preview);
    await tester.pumpAndSettle();
    expect(find.byType(NewsArticleView), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(NewsArticleView), findsNothing);
    expect(preview, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact light news card supports large text and keyboard focus',
      (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(newsTestApp(
        brightness: Brightness.light,
        child: const SingleChildScrollView(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: NewsCard(url: 'https://news.example/feed')))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final title = find.byWidgetPredicate((widget) =>
        widget is EmojiText &&
        widget.text == 'Обновление сервиса: больше удобства каждый день');
    expect(tester.widget<EmojiText>(title).maxLines, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(title)).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(NewsArticleView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'dashboard keeps a 2:1 uncropped banner and the filtered post count',
      (tester) async {
    tester.view.physicalSize = const Size(420, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _PendingNewsRepository();
    await tester.pumpWidget(newsTestApp(
        repository: repository,
        textScaler: const TextScaler.linear(1.2),
        child: const SingleChildScrollView(
            child:
                NewsCard(url: 'https://news.example/feed', tag: 'release'))));
    repository.result.complete(NewsFeedResult(NewsFeed.parse(
        sampleNewsFeed.replaceFirst(
            '<guid>post-2</guid>',
            '<guid>post-2</guid><category>release</category>'
                '<enclosure type="image/png" url="https://news.example/cover.png"/>'),
        Uri.parse('https://news.example/feed'))));
    await tester.pumpAndSettle();
    final cover = find.byType(NewsCover);
    final title = find.byWidgetPredicate((widget) =>
        widget is EmojiText &&
        widget.text == 'Обновление сервиса: больше удобства каждый день');
    expect(tester.widget<NewsCover>(cover).fit, BoxFit.contain);
    expect(tester.getRect(cover).bottom, lessThan(tester.getRect(title).top));
    expect(tester.getSize(cover).aspectRatio, 2);
    expect(
        tester.getSize(cover).width, tester.getSize(find.byType(Card)).width);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('1')),
        findsOneWidget);
    tester.view.physicalSize = const Size(320, 700);
    await tester.pumpAndSettle();
    expect(tester.getRect(cover).bottom, lessThan(tester.getRect(title).top));
    expect(tester.getSize(cover).aspectRatio, 2);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Все новости'));
    await tester.pumpAndSettle();
    expect(find.byType(NewsPage), findsOneWidget);
    expect(find.text('Приложение для телевизора', findRichText: true),
        findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'article footer keeps date left and original right, and fits large text',
      (tester) async {
    final article =
        NewsFeed.parse(sampleNewsFeed, Uri.parse('https://news.example/feed'))
            .articles
            .first;
    await tester
        .pumpWidget(newsTestApp(child: NewsArticleView(article: article)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Открыть оригинал'));
    await tester.pumpAndSettle();
    final date = find.text('22 окт. 2026 г.');
    expect(date, findsOneWidget);
    expect(tester.getTopLeft(date).dx,
        lessThan(tester.getTopLeft(find.text('Открыть оригинал')).dx));
    expect(tester.getTopLeft(date).dy,
        greaterThan(tester.getTopLeft(find.byType(HtmlWidget)).dy));
    expect(find.byType(CloseButton), findsOneWidget);
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Открыть оригинал'), 200,
        scrollable: find.descendant(
            of: find.byType(NewsArticleView),
            matching: find.byType(Scrollable)));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Открыть оригинал')).dy,
        greaterThan(tester.getBottomLeft(date).dy));
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Открыть оригинал'), 200,
        scrollable: find.descendant(
            of: find.byType(NewsArticleView),
            matching: find.byType(Scrollable)));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Открыть оригинал')).right,
        lessThanOrEqualTo(320 - 24));
    expect(find.text('Открыть оригинал').hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(360, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
        newsTestApp(child: const NewsPage(url: 'https://news.example/feed')));
    await tester.pumpAndSettle();
    expect(find.text('Подписаться'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('news uses bundled emoji in headings, HTML emphasis and links',
      (tester) async {
    await tester.pumpWidget(newsTestApp(
        child: const NewsArticleView(
            article: NewsArticle(
      id: 'emoji',
      title: 'Заголовок ⚡️',
      summary: 'Body',
      body:
          '<p><b>⚡️ Жирный текст</b> и <a href="https://example.com">✨ Ссылка</a></p>',
    ))));
    await tester.pumpAndSettle();
    final emojiSpans = <TextSpan>[];
    void visit(InlineSpan span) {
      if (span is! TextSpan) return;
      if (span.text == '⚡️' || span.text == '✨') emojiSpans.add(span);
      span.children?.forEach(visit);
    }

    for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
      visit(rich.text);
    }
    expect(emojiSpans, hasLength(3));
    expect(emojiSpans.every((span) => span.style?.fontFamily == 'Twemoji'),
        isTrue);
    expect(emojiSpans.singleWhere((span) => span.text == '✨').recognizer,
        isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh keeps cached feed at its original position',
      (tester) async {
    final repository = _RefreshingNewsRepository();
    await tester.pumpWidget(newsTestApp(
        repository: repository,
        child: const NewsPage(url: 'https://news.example/feed')));
    await tester.pumpAndSettle();
    final title = find.text('@example');
    final before = tester.getRect(title);
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final progress = find.byType(LinearProgressIndicator);
    expect(tester.widget<LinearProgressIndicator>(progress).value, isNull);
    expect(tester.getRect(title), before);
    repository.done.complete();
    await tester.pumpAndSettle();
    expect(progress, findsNothing);
    expect(tester.getRect(title), before);
  });

  testWidgets('first load uses a skeleton and replaces it with the post',
      (tester) async {
    final pending = _PendingNewsRepository();
    await tester.pumpWidget(newsTestApp(
        repository: pending,
        child: const SingleChildScrollView(
            child: NewsCard(url: 'https://news.example/feed'))));
    await tester.pumpAndSettle();
    expect(find.byType(NewsCardSkeleton), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    pending.result.complete(NewsFeedResult(NewsFeed.parse(
        sampleNewsFeed, Uri.parse('https://news.example/feed'))));
    await tester.pumpAndSettle();
    expect(find.byType(NewsCardSkeleton), findsNothing);
    expect(find.text('Читать'), findsNothing);
    expect(find.text('Все новости'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _PendingNewsRepository extends NewsFeedRepository {
  final result = Completer<NewsFeedResult>();
  @override
  Stream<NewsFeedResult> watch(String url, {bool refresh = false}) =>
      Stream.fromFuture(result.future);
}

class _RefreshingNewsRepository extends NewsFeedRepository {
  final done = Completer<void>();
  @override
  Stream<NewsFeedResult> watch(String url, {bool refresh = false}) async* {
    final feed = NewsFeed.parse(sampleNewsFeed, Uri.parse(url));
    if (refresh) {
      yield NewsFeedResult(feed, isRefreshing: true);
      await done.future;
    }
    yield NewsFeedResult(feed);
  }
}
