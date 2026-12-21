import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/clash/interface.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/connection/connections.dart';
import 'package:gektusclashx/views/connection/item.dart';
import 'package:gektusclashx/widgets/input.dart';
import 'package:gektusclashx/widgets/scaffold.dart';

import '../support/news_test_app.dart';

final sample = Connection(
  id: 'one',
  start: DateTime.utc(2026, 1, 1),
  upload: 1355,
  download: 25213,
  metadata: const Metadata(
      uid: 1,
      network: 'tcp',
      sourceIP: '192.0.2.1',
      sourcePort: '52133',
      destinationIP: '203.0.113.45',
      destinationPort: '443',
      host: 'example.org',
      process: 'Browser',
      remoteDestination: ''),
  chains: const ['Berlin', 'Europe', 'Default'],
  rule: 'DomainSuffix',
  rulePayload: 'example.org',
);

class _Core extends Fake implements ClashHandlerInterface {
  int calls = 0;
  int closed = 0;
  @override
  Future<bool> closeConnections() async {
    closed++;
    return true;
  }

  @override
  Future<String> getConnections() async {
    calls++;
    return jsonEncode({
      'connections': [sample]
    });
  }
}

void main() {
  setUp(initializeNewsTestState);

  test('connection chain, address and searchable rule follow the core snapshot',
      () {
    final item = Connection.fromJson(jsonDecode(jsonEncode(sample)));
    expect(item.outbound, 'Berlin');
    expect(item.routeGroups, ['Default', 'Europe']);
    expect(item.destination, 'example.org:443');
    for (final query in [
      'domainsuffix',
      '443',
      'europe',
      'Browser',
      '203.0.113.45'
    ]) {
      expect(ConnectionsState(connections: [item], query: query).list, [item]);
    }
    expect(
        item
            .copyWith(
                metadata: item.metadata
                    .copyWith(host: '', destinationIP: '2001:db8::1'))
            .destination,
        '[2001:db8::1]:443');
  });

  for (final (width, scale) in [(320.0, 2.0), (390.0, 1.0), (1200.0, 1.0)]) {
    testWidgets('inspect the route, filter, and disconnect at $width',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 820);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? filter;
      var closed = false;
      await tester.pumpWidget(newsTestApp(
        textScaler: TextScaler.linear(scale),
        child: ListView(children: [
          ConnectionRow(
              connection: sample,
              onClickKeyword: (s) => filter = s,
              onBlock: () => closed = true)
        ]),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Berlin', findRichText: true), findsOneWidget);
      await tester.tap(find.text('example.org:443'));
      await tester.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Default / Europe', findRichText: true)),
          findsOneWidget);
      expect(find.text('DomainSuffix · example.org', findRichText: true),
          findsOneWidget);
      final button = find.byIcon(Icons.filter_alt_outlined).last;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(filter, 'Berlin');
      expect(closed, isFalse);
      await tester.tap(find.byIcon(Icons.link_off_rounded));
      expect(closed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('log shows a direct route and suspends the live poll',
      (tester) async {
    final core = _Core();
    clashCore.clashInterface = core;
    globalState.appState =
        globalState.appState.copyWith(pageLabel: PageLabel.tools);
    globalState.appState.requests.add(sample.copyWith(chains: ['DIRECT']));
    await tester.pumpWidget(newsTestApp(
        child: const CommonScaffold(
            title: 'Connections',
            disableBackground: true,
            body: ConnectionsView())));
    await tester.pumpAndSettle();
    expect(find.text('Berlin', findRichText: true), findsOneWidget);
    final strings = AppLocalizations.current;
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.closeAllConnections));
    await tester.pumpAndSettle();
    expect(core.closed, 0);
    await tester.tap(find.text(strings.cancel));
    await tester.pumpAndSettle();
    expect(core.closed, 0);
    await tester.tap(find.text(strings.connectionsLog));
    await tester.pumpAndSettle();
    final calls = core.calls;
    await tester.pump(const Duration(seconds: 4));
    expect(core.calls, calls);
    expect(find.text(strings.connectionDirect, findRichText: true),
        findsOneWidget);
    expect(find.byIcon(Icons.link_off_rounded), findsNothing);
    await tester.tap(find.text(strings.connectionsActive));
    await tester.pumpAndSettle();
    expect(core.calls, greaterThan(calls));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('language options keep a usable minimum dialog width',
      (tester) async {
    await tester.pumpWidget(newsTestApp(
        child: OptionsDialog<int>(
            title: 'Язык',
            options: const [0, 1],
            value: 0,
            textBuilder: (i) => i == 0 ? 'Как в системе' : 'English')));
    await tester.pumpAndSettle();
    final dialog = find
        .descendant(of: find.byType(Dialog), matching: find.byType(Material))
        .first;
    expect(tester.getSize(dialog).width, greaterThanOrEqualTo(280));
    expect(tester.getSize(find.byType(RadioListTile<int>).first).width,
        tester.getSize(find.byType(RadioListTile<int>).last).width);
  });
}
