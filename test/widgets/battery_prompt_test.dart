import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/widgets/battery_prompt.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  var requests = 0;

  Future<void> open(WidgetTester tester,
      {bool connected = true, bool exempt = false}) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [AppLocalizations.delegate],
      home: BatteryPromptHost(
        connected: connected,
        isExempt: () async => exempt,
        request: () async {
          requests++;
        },
        child: const Scaffold(body: Text('Home')),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    requests = 0;
  });

  testWidgets('only a connected user explicitly choosing setup opens Android',
      (tester) async {
    await open(tester, connected: false);
    expect(find.byType(AlertDialog), findsNothing);
    await open(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(requests, 0);
    await tester.tap(find.text(AppLocalizations.current.batteryPromptSetup));
    await tester.pumpAndSettle();
    expect(requests, 1);
  });

  testWidgets('later survives a restart and expires', (tester) async {
    await open(tester);
    await tester.tap(find.text(AppLocalizations.current.appUpdateLater));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.byType(AlertDialog), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getInt('battery_prompt_after'),
        greaterThan(DateTime.now()
            .add(const Duration(days: 2))
            .millisecondsSinceEpoch));
    await prefs.setInt('battery_prompt_after', 1);
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(requests, 0);
  });

  testWidgets('never persists and respects the legacy native prompt flag',
      (tester) async {
    await open(tester);
    await tester.tap(find.text(AppLocalizations.current.batteryPromptNever));
    await tester.pumpAndSettle();
    expect(
        (await SharedPreferences.getInstance()).getBool('battery_opt_prompted'),
        isTrue);
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(requests, 0);
  });

  testWidgets('already exempt or another modal open skips the offer',
      (tester) async {
    await open(tester, exempt: true);
    expect(find.byType(AlertDialog), findsNothing);
    await open(tester, connected: false);
    final host = tester.element(find.text('Home'));
    unawaited(showDialog<void>(
        context: host,
        builder: (_) => const Dialog(child: Text('Another prompt'))));
    await open(tester);
    expect(find.text('Another prompt'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
