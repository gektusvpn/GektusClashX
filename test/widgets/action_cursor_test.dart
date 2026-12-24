import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/views/profiles/add_profile.dart';
import 'package:gektusclashx/widgets/chip.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/update_list.dart';

import '../support/news_test_app.dart';

MouseCursor? get _cursor =>
    RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);

Future<TestGesture> _mouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  return mouse;
}

void main() {
  setUp(initializeNewsTestState);

  testWidgets('import dialog updates the cursor without moving the mouse',
      (tester) async {
    await tester.pumpWidget(newsTestApp(child: const URLFormDialog()));
    await tester.pumpAndSettle();
    final mouse = await _mouse(tester);
    final field = find.byType(TextFormField);
    await mouse.moveTo(tester.getCenter(field));
    expect(_cursor, SystemMouseCursors.text);
    for (final target in [
      find.byIcon(Icons.content_paste_rounded),
      find.byType(TextButton),
    ]) {
      await mouse.moveTo(tester.getCenter(target));
      expect(_cursor, SystemMouseCursors.click, reason: '$target');
    }
    await mouse.moveTo(tester.getCenter(find.byType(FilledButton)));
    expect(_cursor, SystemMouseCursors.basic);
    await tester.enterText(field, 'https://example.invalid/profile');
    await tester.pumpAndSettle();
    expect(_cursor, SystemMouseCursors.click);
    await tester.enterText(field, '');
    await tester.pumpAndSettle();
    expect(_cursor, SystemMouseCursors.basic);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('profile import rows are clickable across their full width',
      (tester) async {
    await tester.pumpWidget(newsTestApp(child: const AddProfileView()));
    await tester.pumpAndSettle();
    final mouse = await _mouse(tester);
    final row = tester.getRect(find.ancestor(
        of: find.byIcon(Icons.link_rounded), matching: find.byType(InkWell)));
    for (final point in [
      row.centerLeft + const Offset(12, 0),
      row.center,
      row.centerRight - const Offset(12, 0),
    ]) {
      await mouse.moveTo(point);
      expect(_cursor, SystemMouseCursors.click);
    }
  });

  testWidgets('settings and filters only advertise available actions',
      (tester) async {
    await tester.pumpWidget(newsTestApp(
        brightness: Brightness.light,
        child: Column(children: [
          UpdateItem(
              name: 'GeoIP', updated: null, busy: false, onUpdate: () {}),
          ProfilePreferenceSwitch(
              title: 'Override',
              description: 'For this profile',
              value: true,
              onChanged: (_) {}),
          SizedBox(
            width: 140,
            child: SettingsChoices<int>(
                labels: const {0: 'Compact view', 1: 'Normal view'},
                value: 0,
                onChanged: (_) {}),
          ),
          Row(children: [
            CommonChip(label: 'Edit', onPressed: () {}),
            const CommonChip(label: 'Disabled'),
            CommonChip(
                label: 'Filter', type: ChipType.delete, onPressed: () {}),
          ]),
        ])));
    await tester.pumpAndSettle();
    final mouse = await _mouse(tester);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
    for (final target in [
      find.byIcon(Icons.sync_rounded),
      find.byType(Switch),
      find.text('Override'),
      find.text('Normal view'),
      find.text('Compact view'),
      find.text('Edit'),
      find.byIcon(Icons.cancel),
    ]) {
      await mouse.moveTo(tester.getCenter(target));
      expect(_cursor, SystemMouseCursors.click, reason: '$target');
    }
    for (final target in [
      find.text('GeoIP', findRichText: true),
      find.text('Filter'),
      find.text('Disabled'),
    ]) {
      await mouse.moveTo(tester.getCenter(target));
      expect(_cursor, SystemMouseCursors.basic, reason: '$target');
    }
  });
}
