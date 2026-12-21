import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/diagnostics.dart';
import 'package:gektusclashx/models/proxy_switch.dart';

void main() {
  const secret = 'https://user:token@192.0.2.1/private';
  test('subscription stages remain distinguishable without logging input', () {
    for (final issue in SubscriptionIssue.values) {
      final error =
          SubscriptionStateError(issue, const FormatException(secret));
      expect(error, isA<StateError>());
      expect(diagnosticError(error),
          'StateError stage=${issue.name} cause=FormatException');
    }
    expect(diagnosticError(StateError(secret)), 'StateError');
    final request = RequestOptions(path: secret);
    expect(
        diagnosticError(DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response:
              Response(requestOptions: request, data: secret, statusCode: 503),
          message: secret,
        )),
        'badResponse (HTTP 503)');
  });

  test('probe totals ignore unknown fields, old cores and duplicate refreshes',
      () {
    final diagnostics = ProbeDiagnostics();
    final stats = <String, Object>{
      'ok': 0,
      'failed': 0,
      'warmOK': 0,
      'warmFailed': 0,
      'warmSkipped': 0,
      'url': secret,
    };
    expect(diagnostics.update(null), isNull);
    expect(diagnostics.update(stats), isNull);
    stats['ok'] = 1;
    stats['warmFailed'] = 1;
    expect(diagnostics.update(stats),
        'core probes total ok=1 failed=0 warmOK=0 warmFailed=1 warmSkipped=0');
    expect(diagnostics.update(stats), isNull);
    stats['failed'] = secret;
    expect(diagnostics.update(stats), isNull);
    stats['failed'] = 1;
    expect(diagnostics.update(stats), contains('failed=1'));
  });

  test('switch logs omit the selected proxy, errors and unexpected values', () {
    final result = ProxySwitchResult.decode(jsonEncode({
      'current': secret,
      'selected': secret,
      'error': secret,
      'status': 'accepted',
      'route-changed': true,
      'cleanup': 'close-failed',
      'already-closed': 2,
      'close-failed': 1,
    }));
    expect(proxySwitchDiagnostic(result),
        'core switch status=accepted routeChanged=true cleanup=close-failed alreadyClosed=2 failed=1');
    final older = ProxySwitchResult.decode(
        jsonEncode({'status': secret, 'cleanup': secret}));
    expect(older!.closeFailed, 0);
    expect(proxySwitchDiagnostic(older), isNot(contains(secret)));
  });
}
