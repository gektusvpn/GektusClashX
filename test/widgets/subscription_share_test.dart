import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/models/models.dart';

import '../support/news_test_app.dart';

void main() {
  setUp(initializeNewsTestState);

  for (final (state, subscription) in [
    ('active', const SubscriptionInfo(total: 100, download: 20)),
    ('exhausted', const SubscriptionInfo(total: 100, download: 100)),
    ('expired', const SubscriptionInfo(total: 100, download: 20, expire: 1)),
  ]) {
    testWidgets('desktop share copies the URL when the subscription is $state',
        (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.pumpWidget(newsTestApp(
          withNews: false,
          subscriptionInfo: subscription,
          subscriptionUrl: ' https://example.com/subscription '));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Копировать ссылку'));
      final share = find.byIcon(Icons.share_rounded);
      final button =
          find.ancestor(of: share, matching: find.byType(FilledButton));
      final target = tester.getRect(button);
      // Hit the transparent padding above the visible button.
      await tester.tapAt(target.topCenter + const Offset(0, 2));
      await tester.pumpAndSettle();
      expect(copied, 'https://example.com/subscription');
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Ссылка подписки скопирована в буфер обмена'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  for (final withPlan in [false, true]) {
    testWidgets(
        'subscription actions have names and touch targets (plan: $withPlan)',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(newsTestApp(
        withNews: false,
        subscriptionUrl: 'https://example.com/subscription',
        extraHeaders: {
          if (withPlan) 'gektusclashx-buyplan': 'https://example.com/plan'
        },
      ));
      await tester.pumpAndSettle();
      final copy = find.descendant(
          of: find.byTooltip('Копировать ссылку'),
          matching: find.byType(FilledButton));
      expect(tester.getSemantics(copy).label, 'Копировать ссылку');
      expect(
          find.descendant(of: copy, matching: find.byIcon(Icons.share_rounded)),
          findsOneWidget);
      final actions = find.byType(FilledButton);
      expect(actions, findsNWidgets(withPlan ? 3 : 2));
      for (final action in actions.evaluate()) {
        final button = find.byWidget(action.widget);
        final surface =
            find.descendant(of: button, matching: find.byType(Material));
        expect(tester.getSize(surface).height, 40);
        expect(tester.getSize(button).height, 48);
        expect(tester.getCenter(surface), tester.getCenter(button));
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }

  testWidgets(
      'only inner corners of the joined subscription actions respond to a press',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(650, 1000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(newsTestApp(
      withNews: false,
      subscriptionUrl: 'https://example.com/subscription',
      extraHeaders: const {'gektusclashx-buyplan': 'https://example.com/plan'},
    ));
    await tester.pumpAndSettle();
    final buttons = find.byType(FilledButton);
    expect(buttons, findsNWidgets(3));
    BorderRadius shape(int index) {
      final material = find.descendant(
          of: buttons.at(index), matching: find.byType(Material));
      return (tester.widget<Material>(material).shape!
              as RoundedRectangleBorder)
          .borderRadius as BorderRadius;
    }

    final bounds = List.generate(3, (i) => tester.getRect(buttons.at(i)));
    for (var i = 0; i < 3; i++) {
      final rest = shape(i);
      expect(rest.topLeft.x, i == 0 ? 20 : 8);
      expect(rest.topRight.x, i == 2 ? 20 : 8);
      expect(buttons.at(i).hitTestable(), findsOneWidget);
      final press = await tester.startGesture(bounds[i].center);
      // Sample the press before a long press opens the share tooltip.
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 200));
      expect(shape(i).topLeft.x, i == 0 ? 20 : 4);
      expect(shape(i).topRight.x, i == 2 ? 20 : 4);
      expect(List.generate(3, (j) => tester.getRect(buttons.at(j))), bounds);
      await press.cancel();
      await tester.pumpAndSettle();
      expect(shape(i), rest);
    }
  });

  testWidgets('share is disabled without a subscription URL', (tester) async {
    await tester.pumpWidget(newsTestApp(withNews: false));
    await tester.pumpAndSettle();
    final button = find.descendant(
        of: find.byTooltip('Копировать ссылку'),
        matching: find.byType(FilledButton));
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(find.byType(SnackBar), findsNothing);
  });
}
