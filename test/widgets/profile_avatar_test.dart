import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/models/profile.dart';
import 'package:gektusclashx/widgets/profile_avatar.dart';

Profile _profile(String? label, {String? serviceName, String id = 'avatar'}) =>
    Profile(
      id: id,
      label: label,
      autoUpdateDuration: const Duration(hours: 1),
      providerHeaders: {
        if (serviceName != null)
          'gektusclashx-servicename':
              'base64:${base64Encode(utf8.encode(serviceName))}',
      },
    );

void main() {
  test('stable hash selects 35 distinct avatar combinations', () {
    expect(
        ProfileAvatar.variantFor('profile-1'), (shapeIndex: 0, colorIndex: 5));
    expect(
        ProfileAvatar.variantFor('my-profile'), (shapeIndex: 4, colorIndex: 3));
    expect(ProfileAvatar.variantFor('second'), (shapeIndex: 3, colorIndex: 3));
    expect(
      {for (var i = 0; i < 1000; i++) ProfileAvatar.variantFor('profile-$i')},
      hasLength(35),
    );
  });

  test('technical labels use the decoded service name or the person icon', () {
    for (final label in [
      null,
      '  ',
      '123 VPN',
      '١ Home',
      '778b2245-ed08-4e4e-b08c-12dc3e058abc',
    ]) {
      expect(
          ProfileAvatar.initialsFor(_profile(label, serviceName: 'Nord Link')),
          'NL');
      expect(ProfileAvatar.initialsFor(_profile(label)), isNull);
    }
    expect(ProfileAvatar.initialsFor(_profile('0123', serviceName: '0123')),
        isNull);
    expect(ProfileAvatar.initialsFor(null), isNull);
  });

  test('initials keep graphemes and use two letters for word names', () {
    for (final (label, initials) in [
      (' Home   VPN ', 'HV'),
      ('Мой профиль', 'МП'),
      ('gektusclashx-test-user', 'G'),
      ('🇸🇪 Second profile', '🇸🇪'),
      ('👩‍💻 Work', '👩‍💻'),
      ('écho', 'É'),
    ]) {
      expect(ProfileAvatar.initialsFor(_profile(label)), initials);
    }
  });

  testWidgets('each contour clips the material and supports outlined geometry',
      (tester) async {
    final ids = <int, String>{};
    for (var i = 0; i < 100 && ids.length < 5; i++) {
      final id = 'profile-$i';
      ids.putIfAbsent(ProfileAvatar.variantFor(id).shapeIndex, () => id);
    }
    expect(ids, hasLength(5));
    await tester.pumpWidget(MaterialApp(
      home: Column(
        children: [
          for (var i = 0; i < 5; i++)
            ProfileAvatar(profile: _profile('Home VPN', id: ids[i]!)),
        ],
      ),
    ));
    final materials = tester.widgetList<Material>(find.descendant(
        of: find.byType(ProfileAvatar), matching: find.byType(Material)));
    final shapes =
        materials.map((material) => material.shape! as OutlinedBorder);
    expect(shapes.toSet(), hasLength(5));
    expect(shapes.elementAt(0), isA<CircleBorder>());
    expect(shapes.elementAt(1), isA<RoundedSuperellipseBorder>());
    const box = Rect.fromLTWH(0, 0, 40, 40);
    for (final material in materials) {
      expect(material.clipBehavior, Clip.antiAlias);
      final shape = material.shape! as OutlinedBorder;
      final border = shape.copyWith(side: const BorderSide(width: 2));
      final outer = border.getOuterPath(box);
      final inner = border.getInnerPath(box);
      expect(outer.contains(box.center), isTrue);
      expect(outer.contains(box.topLeft), isFalse);
      expect(inner.contains(box.center), isTrue);
      expect(inner.getBounds().width, lessThan(outer.getBounds().width));
      expect((border.scale(0.5) as OutlinedBorder).side.width, 1);
      expect(border.copyWith(), border);
      expect(border.copyWith().hashCode, border.hashCode);
    }
    expect(tester.takeException(), isNull);
  });
}
