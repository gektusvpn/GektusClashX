import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/notify/protocol.dart';
import 'package:gektusclashx/notify/views.dart';
import 'package:gektusclashx/views/dashboard/widgets/announce_widget.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';

import '../support/news_test_app.dart';

class _Notices extends NotifyController {
  _Notices() {
    source = 'https://localhost/v1/latest.json';
    items = Feed.parse(
            File('test/fixtures/notify/latest.json').readAsStringSync())
        .items;
  }
  @override
  Future<void> mark(String field, [Notice? notice]) async {
    for (final item in notice == null ? items : [notice]) {
      (journal[item.id] ??= <String, dynamic>{})[field] = true;
    }
    notifyListeners();
  }
}

void main() {
  setUp(initializeNewsTestState);
  for (final mode in [ViewMode.mobile, ViewMode.desktop]) {
    testWidgets('a single notification replaces announce until closed in $mode',
        (tester) async {
      final m = _Notices();
      await tester.pumpWidget(newsTestApp(
          withNews: false,
          extraHeaders: const {'gektusclashx-announce': 'Regular announcement'},
          overrides: [notifyProvider.overrideWith((ref) => m)],
          child: HeroConnect(viewMode: mode)));
      await tester.pumpAndSettle();
      expect(find.byType(NoticeBanner), findsOneWidget);
      expect(find.byType(AnnouncementCard), findsNothing);
      final close = find.descendant(
          of: find.byType(NoticeBanner), matching: find.byIcon(Icons.close));
      await tester.ensureVisible(close);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(NoticeBanner), findsNothing);
      expect(find.byType(AnnouncementCard), findsOneWidget);
    });
  }
  for (final b in Brightness.values) {
    testWidgets('center opens the target and marks it read, $b',
        (tester) async {
      final m = _Notices();
      final n = m.items[1];
      await tester.pumpWidget(newsTestApp(
          overrides: [notifyProvider.overrideWith((ref) => m)],
          brightness: b,
          child: NotificationCenter(target: n.id)));
      await tester.pumpAndSettle();
      expect(find.text(n.title), findsOneWidget);
      expect(m.isRead(n), isTrue);
      expect(m.unread, 3);
      expect(find.text('3 непрочитанных'), findsOneWidget);
      expect(find.textContaining('localhost'), findsNothing);
      expect(tester.getTopLeft(find.text(n.title)).dy,
          lessThan(tester.getTopLeft(find.text(n.message)).dy));
      await tester.tap(find.text('Прочитать все'));
      await tester.pumpAndSettle();
      expect(m.unread, 0);
      expect(find.text('Всё прочитано'), findsOneWidget);
      expect(find.text('Прочитать все'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('settings at large text scale on small screens', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(newsTestApp(
        overrides: [notifyProvider.overrideWith((ref) => _Notices())],
        textScaler: const TextScaler.linear(2),
        child: const NotifySettings()));
    await tester.pumpAndSettle();
    expect(find.textContaining('localhost'), findsNothing);
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      expect(find.text('Системные уведомления'), findsOneWidget);
      expect(find.text('Настройки уведомлений Android'), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });
}
