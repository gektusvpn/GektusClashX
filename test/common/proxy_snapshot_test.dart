import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/proxy_snapshot.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';

void main() {
  const group = Group(name: 'Route', type: GroupType.Selector);
  test('only a live selection disappearing in the same profile is reported',
      () {
    final changes = LocationChanges();
    const saved = {'Route': 'Berlin'};
    final before = group.copyWith(now: 'Berlin', all: const [
      Proxy(name: 'Berlin', type: 'Vless'),
      Proxy(name: 'EU', type: 'Fallback'),
    ]);
    final after = group
        .copyWith(now: 'EU', all: const [Proxy(name: 'EU', type: 'Fallback')]);
    expect(changes.observe('A', saved, [before]), isEmpty);
    expect(changes.observe('B', saved, [after]), isEmpty);
    expect(changes.observe('A', saved, [after]), isEmpty);
    expect(changes.observe('A', saved, [before]), isEmpty);
    expect(changes.observe('A', saved, [after]), [after]);
    expect(changes.observe('A', saved, [after]), isEmpty);
    expect(changes.observe('A', saved, [before]), isEmpty);
    changes.reset();
    expect(changes.observe('A', saved, [after]), isEmpty);
  });

  const context = (
    profile: 'profile',
    globalOverride: false,
    declaredGroups: <String>[],
    globalMembers: <String>[],
  );

  test('model ownership and projection determine whether to send a validator',
      () {
    final groups = [group];
    final receipt = ProxyListReceipt('token', context, groups);
    expect(receipt.tokenFor(context, groups), 'token');
    expect(receipt.tokenFor(context, []), isNull);
    expect(receipt.tokenFor(context, [group]), isNull);
    expect(
        receipt.tokenFor(
          (
            profile: 'other',
            globalOverride: false,
            declaredGroups: <String>[],
            globalMembers: <String>[],
          ),
          groups,
        ),
        isNull);
    expect(
        receipt.tokenFor(
          (
            profile: 'profile',
            globalOverride: true,
            declaredGroups: <String>[],
            globalMembers: <String>[],
          ),
          groups,
        ),
        isNull);
  });

  test('a short reply skips construction, a lost response authorizes nothing',
      () {
    var built = 0;
    List<Group> build(Map _) {
      built++;
      return [group];
    }

    final lost = decodeProxyListReply({}, null, build);
    expect(lost.snapshot, isNull);
    expect(lost.groups, isEmpty);
    expect(
        () => decodeProxyListReply(
            {'snapshot': 'old', 'notModified': true}, 'new', build),
        throwsFormatException);
    expect(
        () => decodeProxyListReply(
            {'snapshot': 'token', 'notModified': true}, null, build),
        throwsFormatException);
    expect(built, 0);
    final full = decodeProxyListReply({
      'snapshot': 'token',
      'proxies': {'Route': {}},
    }, null, build);
    expect(full.groups, [group]);
    final short = decodeProxyListReply(
        {'snapshot': 'token', 'notModified': true}, full.snapshot, build);
    expect(short.groups, isNull);
    expect(built, 1);
  });
}
