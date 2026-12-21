import 'package:gektusclashx/models/models.dart';

typedef ProxyListContext = ({
  String? profile,
  bool globalOverride,
  List<String> declaredGroups,
  List<String> globalMembers,
});

/// The validator is usable only while the corresponding models are published.
class ProxyListReceipt {
  const ProxyListReceipt(this.token, this.context, this.groups);

  final String token;
  final ProxyListContext context;
  final List<Group> groups;

  String? tokenFor(ProxyListContext current, List<Group> published) =>
      current == context && identical(published, groups) && published.isNotEmpty
          ? token
          : null;
}

({String? snapshot, List<Group>? groups}) decodeProxyListReply(
  Map reply,
  String? sentToken,
  List<Group> Function(Map) buildGroups,
) {
  if (reply.isEmpty) return (snapshot: null, groups: <Group>[]);
  final token = reply['snapshot'] as String;
  if (reply['notModified'] == true) {
    if (sentToken == null || sentToken != token) {
      throw const FormatException('Unexpected proxy snapshot confirmation');
    }
    return (snapshot: token, groups: null);
  }
  final proxies = reply['proxies'] as Map;
  if (proxies.isEmpty) return (snapshot: null, groups: <Group>[]);
  return (snapshot: token, groups: buildGroups(proxies));
}

/// Only a change from a confirmed selection in this profile is a removal.
/// A saved preference may legitimately be absent for many refreshes.
class LocationChanges {
  String? _profile;
  Map<String, String> _active = {};

  void reset() {
    _profile = null;
    _active.clear();
  }

  List<Group> observe(String profile, SelectedMap saved, List<Group> groups) {
    final removed = <Group>[];
    if (profile == _profile) {
      for (final group in groups) {
        final previous = _active[group.name];
        if (previous != null &&
            previous == saved[group.name] &&
            group.realNow.isNotEmpty &&
            previous != group.realNow &&
            group.all.isNotEmpty &&
            !group.all.any((member) => member.name == previous)) {
          removed.add(group);
        }
      }
    }
    _profile = profile;
    _active = {
      for (final group in groups)
        if (group.realNow.isNotEmpty) group.name: group.realNow,
    };
    return removed;
  }
}
