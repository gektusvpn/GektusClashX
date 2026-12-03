import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/models/models.dart';

void main() {
  test('compact list entries preserve nested groups and selectable nodes', () {
    final views = jsonDecode(r'''
{
  "Nested": {
    "type": "URLTest", "name": "Nested", "now": "Łódź 🌍",
    "all": ["Łódź 🌍", "B"], "fixed": "", "icon": "icon.svg",
    "testUrl": "", "hidden": false, "expectedStatus": "204"
  },
  "Łódź 🌍": {
    "type": "Direct", "name": "Łódź 🌍", "serverDescription": "зелёный \"узел\""
  },
  "B": {"type": "Direct", "name": "B", "provider-name": "lte"}
}
''') as Map<String, dynamic>;
    final groupJson = Map<String, dynamic>.from(views['Nested'] as Map);
    final names = groupJson['all'] as List;
    groupJson['all'] = [
      for (final name in names) Map<String, dynamic>.from(views[name] as Map),
    ];
    final group = Group.fromJson(groupJson);

    expect(group.all.map((proxy) => proxy.name), ['Łódź 🌍', 'B']);
    expect(group.all.first.serverDescription, 'зелёный "узел"');
    expect(group.all.last.serverDescription, isNull);
    expect(group.now, 'Łódź 🌍');
    expect(group.fixed, '');
    expect(group.testUrl, '');
    expect(group.icon, 'icon.svg');
    final nested = Proxy.fromJson(views['Nested'] as Map<String, dynamic>);
    expect(nested.now, 'Łódź 🌍');
  });
}
