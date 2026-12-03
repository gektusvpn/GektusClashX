import 'dart:convert';

class ProxySwitchResult {
  const ProxySwitchResult({
    required this.status,
    required this.revision,
    required this.snapshotKey,
    required this.current,
    required this.selected,
    required this.automatic,
    required this.routeChanged,
    required this.modeChanged,
    required this.selectionChanged,
    this.selections = const {},
    this.cleanup,
    this.error,
  });

  final String status;
  final String revision;
  final String snapshotKey;
  final String current;
  final String selected;
  final bool automatic;
  final bool routeChanged;
  final bool modeChanged;
  final bool selectionChanged;
  final Map<String, String> selections;
  final String? cleanup;
  final String? error;

  bool get accepted => status == 'accepted';

  static ProxySwitchResult? decode(String reply) {
    try {
      final map = jsonDecode(reply) as Map<String, dynamic>;
      return ProxySwitchResult(
        status: map['status'] as String,
        revision: map['revision'] as String? ?? '',
        snapshotKey: map['snapshot-key'] as String? ?? '',
        current: map['current'] as String? ?? '',
        selected: map['selected'] as String? ?? '',
        automatic: map['automatic'] == true,
        routeChanged: map['route-changed'] == true,
        modeChanged: map['mode-changed'] == true,
        selectionChanged: map['selection-changed'] == true,
        selections:
            Map<String, String>.from(map['selections'] as Map? ?? const {}),
        cleanup: map['cleanup'] as String?,
        error: map['error'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}
