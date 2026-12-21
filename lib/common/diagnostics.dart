import 'package:dio/dio.dart';

import '../models/proxy_switch.dart';

/// Only fixed codes cross the boundary into the application log. In particular,
/// a StateError from the core may contain a full configuration or a private URL.
enum SubscriptionIssue {
  missingRedirect('Subscription redirect has no destination'),
  tooLarge('Subscription exceeds 16 MiB'),
  awaitingConfirmation('A subscription update is awaiting core confirmation'),
  writeCandidate('Could not stage subscription data'),
  parseCandidate('Could not parse the staged subscription'),
  writeJournal('Could not save the subscription journal'),
  restoreMetadata('Could not restore subscription metadata'),
  evaluate('Could not prepare the subscription configuration'),
  profileMismatch('Subscription journal refers to a different profile'),
  recoveryUnconfirmed('Subscription recovery is unconfirmed'),
  setupTimeout('Subscription setup timed out without confirmation'),
  setupUnavailable('Subscription setup response unavailable'),
  setupPending('Subscription setup is still pending'),
  receiptMismatch('Subscription setup receipt does not match'),
  coreRejected('Core rejected the subscription update'),
  saveMetadata('Could not save subscription metadata'),
  saveSettings('Could not save provider settings'),
  saveSnapshot('Could not save autonomous configuration'),
  savePending('Could not save the pending subscription');

  const SubscriptionIssue(this.description);
  final String description;
}

class SubscriptionStateError extends StateError {
  SubscriptionStateError(this.issue, [Object? cause])
      : causeType = cause?.runtimeType,
        super(issue.description);

  final SubscriptionIssue issue;
  final Type? causeType;
}

String diagnosticError(Object error) => switch (error) {
      SubscriptionStateError(:final issue, :final causeType) =>
        'StateError stage=${issue.name}${causeType == null ? "" : " cause=$causeType"}',
      DioException() =>
        '${error.type.name} (HTTP ${error.response?.statusCode ?? "unavailable"})',
      _ => error.runtimeType.toString(),
    };

/// Process totals are supplied by recent cores during normal group refreshes.
/// Never print an arbitrary reply field or the proxy snapshot itself.
class ProbeDiagnostics {
  String? _last;

  String? update(Object? data) {
    if (data
        case {
          'ok': final int ok,
          'failed': final int failed,
          'warmOK': final int warmOK,
          'warmFailed': final int warmFailed,
          'warmSkipped': final int warmSkipped,
        }) {
      final line = 'core probes total ok=$ok failed=$failed '
          'warmOK=$warmOK warmFailed=$warmFailed warmSkipped=$warmSkipped';
      if (_last == line) return null;
      _last = line;
      if (ok + failed + warmOK + warmFailed + warmSkipped > 0) return line;
    }
    return null;
  }
}

String proxySwitchDiagnostic(ProxySwitchResult? reply) {
  if (reply == null) return 'core switch status=unavailable';
  const states = {'accepted', 'pending', 'stale', 'rejected'};
  const cleanups = {'closing', 'closed', 'close-failed', 'dns-reset'};
  final status = states.contains(reply.status) ? reply.status : 'unknown';
  final cleanup = cleanups.contains(reply.cleanup) ? reply.cleanup : 'none';
  return 'core switch status=$status routeChanged=${reply.routeChanged} '
      'cleanup=$cleanup alreadyClosed=${reply.alreadyClosed} failed=${reply.closeFailed}';
}
