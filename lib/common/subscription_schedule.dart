import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:gektusclashx/models/profile.dart';

/// Zero means the profile has never been fetched. Null disables scheduling.
int? subscriptionDeadline(Profile? profile) {
  if (profile == null || !profile.realAutoUpdate) return null;
  return profile.lastUpdateDate
          ?.add(profile.autoUpdateDuration)
          .millisecondsSinceEpoch ??
      0;
}

bool subscriptionDue(Profile profile, DateTime now) {
  final deadline = subscriptionDeadline(profile);
  return deadline != null &&
      deadline <= now.millisecondsSinceEpoch &&
      !profile.isUpdating;
}

bool transientSubscriptionFailure(Object error) => switch (error) {
      SocketException() || TimeoutException() => true,
      DioException(response: final response?) =>
        response.statusCode == 408 || (response.statusCode ?? 0) >= 500,
      DioException(
        type: DioExceptionType.connectionError ||
            DioExceptionType.connectionTimeout ||
            DioExceptionType.receiveTimeout ||
            DioExceptionType.sendTimeout
      ) =>
        true,
      _ => false,
    };
