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
