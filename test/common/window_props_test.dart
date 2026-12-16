import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/window.dart';
import 'package:gektusclashx/models/config.dart';

void main() {
  test('desktop migration widens a legacy compact window exactly once', () {
    const old = WindowProps(width: 450, height: 800, top: 15, left: 1100);
    expect(startupWindowProps(old, introduced: false), defaultWindowProps);
    expect(startupWindowProps(old, introduced: true), old);
    const wide = WindowProps(width: 1280, height: 900, left: 50, top: 20);
    expect(startupWindowProps(wide, introduced: false), wide);
  });

  test('a new window starts wide and saved compact sizes are restored', () {
    final defaults = WindowProps.fromJson(null);
    expect(defaults.width, 1024);
    expect(defaults.height, 720);
    final compact = WindowProps.fromJson({'width': 450, 'height': 680});
    expect(compact.width, 450);
    expect(compact.height, 680);
  });

  test('legacy props and scale serialize compatibly', () {
    final legacy = WindowProps.fromJson({'left': 0, 'top': -100, 'width': 500});
    expect(legacy.left, 0);
    expect(legacy.top, -100);
    expect(legacy.positionScale, isNull);
    final updated = legacy.copyWith(positionScale: 1.5);
    expect(WindowProps.fromJson(updated.toJson()), updated);
  });
  test('bad geometry is sanitized without losing unrelated config', () {
    final data = jsonDecode(jsonEncode(Config(themeProps: defaultThemeProps)))
        as Map<String, dynamic>;
    data['windowProps'] = {
      'width': 'bad',
      'height': -20,
      'left': double.nan,
      'top': double.infinity,
      'positionScale': 0
    };
    data['currentProfileId'] = 'keep-me';
    final config = Config.fromJson(data);
    expect(config.currentProfileId, 'keep-me');
    expect(config.windowProps, const WindowProps());
    data['windowProps'] = 'broken';
    expect(Config.fromJson(data).currentProfileId, 'keep-me');
    expect(Config.fromJson(data).windowProps, const WindowProps());
  });
}
