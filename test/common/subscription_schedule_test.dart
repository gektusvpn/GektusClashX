import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/subscription_schedule.dart';
import 'package:gektusclashx/models/profile.dart';

void main() {
  test(
      'honors the profile update interval and ignores local and disabled profiles',
      () {
    final last = DateTime.utc(2026, 12, 1);
    final remote = Profile(
        id: 'a',
        url: 'https://example.invalid',
        lastUpdateDate: last,
        autoUpdateDuration: const Duration(hours: 3));
    final next = last.add(const Duration(hours: 3));
    expect(subscriptionDeadline(remote), next.millisecondsSinceEpoch);
    expect(subscriptionDue(remote, next.subtract(const Duration(seconds: 1))),
        isFalse);
    expect(subscriptionDue(remote, next), isTrue);
    expect(subscriptionDue(remote.copyWith(isUpdating: true), next), isFalse);
    expect(subscriptionDeadline(remote.copyWith(url: '')), isNull);
    expect(subscriptionDeadline(remote.copyWith(autoUpdate: false)), isNull);
    expect(subscriptionDeadline(remote.copyWith(lastUpdateDate: null)), 0);
    expect(subscriptionDeadline(null), isNull);
  });

  test('only transient network failures get a fast retry', () {
    final options = RequestOptions();
    DioException http(int code) => DioException(
        requestOptions: options,
        response: Response<void>(requestOptions: options, statusCode: code));
    expect(transientSubscriptionFailure(http(503)), isTrue);
    expect(transientSubscriptionFailure(http(403)), isFalse);
    expect(transientSubscriptionFailure(http(404)), isFalse);
    expect(transientSubscriptionFailure(const FormatException()), isFalse);
  });
}
