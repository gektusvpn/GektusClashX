import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/progress_theme.dart';
import 'package:gektusclashx/widgets/subscription_info_view.dart';

import '../support/news_test_app.dart';

class _RecordingConnectionController extends AppController {
  _RecordingConnectionController(
      BuildContext context, WidgetRef ref, this.requests)
      : _testRef = ref,
        super(context, ref);

  final WidgetRef _testRef;
  final List<bool> requests;

  @override
  Future<void> updateStatus(bool isStart, {bool startup = false}) async {
    requests.add(isStart);
    _testRef.read(runTimeProvider.notifier).value = isStart ? 0 : null;
  }
}

Widget _connectionDashboard(bool tv, List<bool> requests) => Consumer(
      builder: (context, ref, _) {
        globalState.appController =
            _RecordingConnectionController(context, ref, requests);
        return tv
            ? const HeroConnect()
            : const Column(
                children: [
                  Expanded(child: HeroConnect()),
                  HomeActionArea(),
                ],
              );
      },
    );

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
        'subscription refresh loader is delayed and readable ($brightness)',
        (tester) async {
      initializeNewsTestState();
      final updating = StateProvider<bool>((_) => false);
      await tester.pumpWidget(newsTestApp(
        brightness: brightness,
        withNews: false,
        watchProfileUpdating: (ref) => ref.watch(updating),
      ));
      await tester.pumpAndSettle();
      final hero = find.byType(HeroConnect);
      final button = find.ancestor(
          of: find.text('Обновить'), matching: find.byType(FilledButton));
      final container = ProviderScope.containerOf(tester.element(hero));
      final state = container.read(updating.notifier);
      final refreshIcon = find.descendant(
          of: button, matching: find.byIcon(Icons.refresh_rounded));
      final loader = find.byType(ExpressiveLoadingIndicator);
      final status = find.bySemanticsLabel('Обновление подписки');
      final initialSize = tester.getSize(button);

      state.state = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(status, findsNothing);
      expect(refreshIcon, findsOneWidget);
      state.state = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(loader, findsNothing);

      state.state = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(status, findsOneWidget);
      expect(refreshIcon, findsNothing);
      expect(tester.getSize(button), initialSize);
      expect(
          find.descendant(
              of: button, matching: find.byType(CircularProgressIndicator)),
          findsNothing);
      final foreground =
          tester.widget<ExpressiveLoadingIndicator>(loader).color;
      final surface = tester
          .widget<Material>(
              find.descendant(of: button, matching: find.byType(Material)))
          .color!;
      final a = foreground.computeLuminance();
      final b = surface.computeLuminance();
      expect(a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05),
          greaterThanOrEqualTo(3));

      final platform = tester.binding.platformDispatcher;
      addTearDown(platform.clearAccessibilityFeaturesTestValue);
      platform.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);
      expect(status, findsOneWidget);

      state.state = false;
      await tester.pumpAndSettle();
      expect(status, findsNothing);
      expect(refreshIcon, findsOneWidget);
    });
  }

  testWidgets('quota refill follows the local calendar and subscription limits',
      (tester) async {
    initializeNewsTestState();
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final tomorrow = DateUtils.addDaysToDate(today, 1);
    final future = DateTime(now.year + 1, 5, 1);
    for (final (index, example) in [
      (today, 1000, null, 'Сброс трафика сегодня'),
      (tomorrow, 1000, null, 'Сброс трафика завтра'),
      (future, 1000, null, 'Сброс трафика 1 мая'),
      (tomorrow, 0, future, null),
      (tomorrow, 1000, today.subtract(const Duration(days: 1)), null),
      (future, 1000, tomorrow, null),
      (tomorrow, 1000, tomorrow, null),
      (null, 1000, null, null),
      (DateUtils.addDaysToDate(today, -1), 1000, null, null),
    ].indexed) {
      final (reset, total, expiration, label) = example;
      await tester.pumpWidget(KeyedSubtree(
        key: ValueKey(index),
        child: newsTestApp(
          withNews: false,
          subscriptionInfo: SubscriptionInfo(
            download: 42,
            total: total,
            expire: (expiration?.millisecondsSinceEpoch ?? 0) ~/ 1000,
          ),
          extraHeaders: {
            if (reset != null)
              'subscription-refill-date':
                  '${reset.millisecondsSinceEpoch ~/ 1000}',
          },
        ),
      ));
      await tester.pumpAndSettle();
      if (label == null) {
        expect(find.textContaining('Сброс трафика'), findsNothing);
      } else {
        final labelFinder = find.text(label);
        final bar = tester.getRect(find.byType(LinearProgressIndicator));
        final labelBox = tester.getRect(labelFinder);
        expect(labelBox.top - bar.bottom, 8);
        expect(labelBox.left, bar.left);
        final style = tester.widget<Text>(labelFinder).style!;
        final theme = Theme.of(tester.element(labelFinder));
        expect(style.fontSize, theme.textTheme.bodySmall!.fontSize);
        expect(style.color, theme.colorScheme.onSurfaceVariant);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('dashboard shows localized usage and expiration states',
      (tester) async {
    initializeNewsTestState();
    const gib = 1024 * 1024 * 1024;
    final now = DateTime.now();
    final future = DateTime(now.year + 1, 8, 14);
    for (final example in [
      (null, 'Бессрочно', 'Тарифы'),
      (future, 'до 14.08.${future.year}', 'Продлить'),
      (
        now.add(const Duration(days: 2, hours: 1)),
        'Осталось 2 дн.',
        'Продлить'
      ),
      (now.subtract(const Duration(minutes: 1)), 'Истекла', 'Продлить'),
    ]) {
      final (expiration, status, action) = example;
      await tester.pumpWidget(KeyedSubtree(
        key: ValueKey(status),
        child: newsTestApp(
          withNews: false,
          subscriptionInfo: SubscriptionInfo(
            total: 400 * gib,
            download: (32.17 * gib).round(),
            expire: (expiration?.millisecondsSinceEpoch ?? 0) ~/ 1000,
          ),
          extraHeaders: const {'gektusclashx-buyplan': 'https://example.com'},
        ),
      ));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
            (widget) => widget is Text && widget.semanticsLabel == '32,17 ГБ'),
        findsOneWidget,
      );
      expect(find.text('из 400 ГБ'), findsOneWidget);
      expect(find.text(status), findsOneWidget);
      expect(find.text(action), findsOneWidget);
      expect(find.text('Истекает'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('over-quota traffic has bounded, numeric accessible progress',
      (tester) async {
    await AppLocalizations.load(const Locale('en'));
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
          useMaterial3: true, progressIndicatorTheme: materialProgressTheme),
      home: const Scaffold(
          body: SubscriptionInfoView(
              subscriptionInfo: SubscriptionInfo(download: 200, total: 100))),
    ));
    await tester.pumpAndSettle();
    final indicator = find.byType(LinearProgressIndicator);
    expect(tester.widget<LinearProgressIndicator>(indicator).value, 1);
    final node = tester.getSemantics(indicator);
    expect(node.label, contains('Traffic'));
    expect(node.value, '100');
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('deadline warning adapts to the theme while traffic stays green',
      (tester) async {
    initializeNewsTestState();
    final warningColors = <Color>{};
    for (final brightness in Brightness.values) {
      for (final seed in [const Color(0xffaecc8b), const Color(0xff4b66c1)]) {
        await tester.pumpWidget(KeyedSubtree(
          key: ValueKey((brightness, seed)),
          child: newsTestApp(
            withNews: false,
            brightness: brightness,
            seedColor: seed,
            subscriptionInfo: SubscriptionInfo(
              total: 100,
              download: 77,
              expire: DateTime.now()
                      .add(const Duration(days: 2, hours: 1))
                      .millisecondsSinceEpoch ~/
                  1000,
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final status = find.text('Осталось 2 дн.');
        final textColor = tester.widget<Text>(status).style!.color!;
        final badge = tester.widget<Container>(find
            .ancestor(
                of: status,
                matching: find.byWidgetPredicate((widget) =>
                    widget is Container &&
                    widget.decoration is ShapeDecoration))
            .first);
        final background = (badge.decoration! as ShapeDecoration).color!;
        final luminances = [
          textColor.computeLuminance(),
          background.computeLuminance(),
        ]..sort();
        expect((luminances.last + 0.05) / (luminances.first + 0.05),
            greaterThanOrEqualTo(4.5));
        expect(HSLColor.fromColor(textColor).hue, inInclusiveRange(25, 65));
        final indicator = find.byType(LinearProgressIndicator);
        final colors = Theme.of(tester.element(indicator)).colorScheme;
        expect(tester.widget<LinearProgressIndicator>(indicator).color,
            colors.primary);
        warningColors.add(textColor);
      }
    }
    expect(warningColors, hasLength(4));
  });

  testWidgets('traffic color follows quota independently of the deadline',
      (tester) async {
    initializeNewsTestState();
    final now = DateTime.now();
    for (final (used, expired) in [
      (90, false),
      (91, false),
      (100, false),
      (110, false),
      (110, true),
    ]) {
      final expiry = now.add(Duration(days: expired ? -1 : 30));
      await tester.pumpWidget(KeyedSubtree(
        key: ValueKey((used, expired)),
        child: newsTestApp(
          withNews: false,
          subscriptionInfo: SubscriptionInfo(
            download: used,
            total: 100,
            expire: expiry.millisecondsSinceEpoch ~/ 1000,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final finder = find.byType(LinearProgressIndicator);
      final indicator = tester.widget<LinearProgressIndicator>(finder);
      final colors = Theme.of(tester.element(finder)).colorScheme;
      if (expired) {
        expect(indicator.color, colors.outline);
      } else if (used >= 100) {
        expect(indicator.color, colors.error);
      } else if (used > 90) {
        expect(
            HSLColor.fromColor(indicator.color!).hue, inInclusiveRange(25, 65));
      } else {
        expect(indicator.color, colors.primary);
      }
      expect(indicator.value, (used / 100).clamp(0.0, 1.0));
      expect(indicator.stopIndicatorColor, indicator.color);
      final amount = tester.widget<Text>(find.byWidgetPredicate(
          (widget) => widget is Text && widget.semanticsLabel == '$used Б'));
      final amountColor = expired
          ? colors.onSurfaceVariant
          : used >= 100
              ? colors.error
              : colors.onSurface;
      expect(amount.style!.color, amountColor);
      final unit =
          (amount.textSpan! as TextSpan).children!.whereType<TextSpan>().single;
      expect(unit.text, 'Б');
      expect(unit.style!.color, amountColor);
    }
  });

}
