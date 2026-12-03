import 'package:gektusclashx/models/proxy_switch.dart';

/// Tracks only the latest outstanding intent for each profile and group.
class ProxySwitchIntents {
  final _latest = <(String, String), int>{};
  int _revision = 0;

  int begin(String profile, String group) =>
      _latest[(profile, group)] = ++_revision;

  bool isCurrent(String profile, String group, int intent) =>
      _latest[(profile, group)] == intent;

  void retainProfile(String? profile) =>
      _latest.removeWhere((key, _) => key.$1 != profile);

  void finish(String profile, String group, int intent) {
    if (isCurrent(profile, group, intent)) _latest.remove((profile, group));
  }
}

/// An unanswered mutation is reconciled with the receipt, never sent again.
Future<ProxySwitchResult?> resolveProxySwitch({
  required Future<ProxySwitchResult?> Function() send,
  required Future<ProxySwitchResult?> Function() lookup,
}) async {
  final reply = await send();
  if (reply == null || reply.accepted) return lookup();
  return reply;
}
