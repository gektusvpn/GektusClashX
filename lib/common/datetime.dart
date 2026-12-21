import 'package:gektusclashx/common/app_localizations.dart';

extension DateTimeExtension on DateTime {
  bool get isBeforeNow => isBefore(DateTime.now());

  bool isBeforeSecure(DateTime? dateTime) {
    if (dateTime == null) {
      return false;
    }
    return isBefore(dateTime);
  }

  String get lastUpdateTimeDesc {
    final currentDateTime = DateTime.now();
    final difference = currentDateTime.difference(this);
    final days = difference.inDays;
    if (days >= 365) return appLocalizations.yearsAgo(days ~/ 365);
    if (days >= 30) return appLocalizations.monthsAgo(days ~/ 30);
    if (days >= 1) return appLocalizations.daysAgo(days);
    if (difference.inHours >= 1) {
      return appLocalizations.hoursAgo(difference.inHours);
    }
    if (difference.inMinutes >= 1) {
      return appLocalizations.minutesAgo(difference.inMinutes);
    }
    return appLocalizations.just;
  }

  String get show => toIso8601String().substring(0, 10);
}
