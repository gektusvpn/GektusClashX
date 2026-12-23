import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/widgets/input.dart';
import 'package:gektusclashx/widgets/list.dart';
import 'package:gektusclashx/widgets/sheet.dart';
import 'package:gektusclashx/widgets/tv_external_link_dialog.dart';

void main() {
  setUp(() async => AppLocalizations.load(const Locale('en')));

  testWidgets('TV arrows browse languages, Back cancels and OK confirms once',
      (tester) async {
    final results = <int?>[];
    await tester.pumpWidget(ProviderScope(
      overrides: [isAndroidTVProvider.overrideWith((_) async => true)],
      child: MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                        onPressed: () async {
                          results.add(await showDialog<int>(
                              context: context,
                              builder: (_) => OptionsDialog<int>(
                                    title: 'Language',
                                    options: const [0, 1, 2],
                                    value: 1,
                                    textBuilder: (i) =>
                                        ['English', 'Русский', '日本語'][i],
                                  )));
                        },
                        child: const Text('Open'),
                      )))),
    ));
    for (final cancel in [true, false]) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(Focus.of(tester.element(find.text('Русский'))).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(Focus.of(tester.element(find.text('日本語'))).hasFocus, isTrue);
      expect(
          tester
              .widget<ListTile>(find.widgetWithText(ListTile, 'Русский'))
              .selected,
          isTrue);
      expect(results, cancel ? isEmpty : equals([null]));
      if (cancel) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
      }
      await tester.pumpAndSettle();
    }
    expect(results, [null, 2]);
  });

  testWidgets('TV link dialog fits, focuses Close and returns to its launcher',
      (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final launcher = FocusNode();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: Builder(
          builder: (context) => TextButton(
                autofocus: true,
                focusNode: launcher,
                onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => TVExternalLinkDialog(
                        uri: Uri.parse('https://example.com/'))),
                child: const Text('Open'),
              )),
    )));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.byType(TVExternalLinkDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
    final close =
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'Close'));
    expect(Focus.of(tester.element(find.text('Close'))).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(find.text('Open on TV'))).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(close.onPressed, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.byType(TVExternalLinkDialog), findsNothing);
    expect(launcher.hasPrimaryFocus, isTrue);
    await tester.pumpWidget(const SizedBox());
    launcher.dispose();
  });

  for (final tv in [false, true]) {
    testWidgets('setting uses one focus stop and toggles once (TV: $tv)',
        (tester) async {
      final first = FocusNode();
      final next = FocusNode();
      var changes = 0;
      await tester.pumpWidget(ProviderScope(
        overrides: [isAndroidTVProvider.overrideWith((ref) async => tv)],
        child: MaterialApp(
            home: Scaffold(
                body: Column(children: [
          ListItem.switchItem(
            focusNode: first,
            title: const Text('Setting'),
            delegate: SwitchDelegate(value: false, onChanged: (_) => changes++),
          ),
          TextButton(
              focusNode: next, onPressed: () {}, child: const Text('Next')),
        ]))),
      ));
      await tester.pumpAndSettle();
      first.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(
          tv ? LogicalKeyboardKey.select : LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(changes, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(next.hasPrimaryFocus, isTrue);
      await tester.pumpWidget(const SizedBox());
      first.dispose();
      next.dispose();
    });
  }

  testWidgets('TV settings open in a centered dialog with content focus',
      (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final option = FocusNode();
    await tester.pumpWidget(ProviderScope(
      overrides: [isAndroidTVProvider.overrideWith((ref) async => true)],
      child: MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      autofocus: true,
                      onPressed: () => showExtend<void>(context,
                          builder: (_, type) => AdaptiveSheetScaffold(
                              type: type,
                              title: 'Settings',
                              body: SingleChildScrollView(
                                  child: Column(children: [
                                SizedBox(
                                    height: 64,
                                    child: ListView(
                                      scrollDirection: Axis.horizontal,
                                      children: [
                                        TextButton(
                                            focusNode: option,
                                            onPressed: () {},
                                            child: const Text('Option'))
                                      ],
                                    )),
                                // Lazy list children attach after this button.
                                TextButton(
                                    onPressed: () {},
                                    child: const Text('Lower option')),
                              ])))),
                      child: const Text('Open'))))),
    ));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(AdaptiveSheetScaffold));
    expect(rect.center.dx, 480);
    expect(rect.width, 640);
    expect(option.hasPrimaryFocus, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    option.dispose();
  });
}
