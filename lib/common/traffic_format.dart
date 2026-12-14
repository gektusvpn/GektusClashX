import 'dart:math' as math;

import 'package:gektusclashx/l10n/l10n.dart';
import 'package:intl/intl.dart';

({String amount, String unit}) formatTrafficBytes(
  int bytes,
  String locale,
  AppLocalizations strings,
) {
  final units = [
    strings.byteUnit,
    strings.kilobyteUnit,
    strings.megabyteUnit,
    strings.gigabyteUnit,
    strings.terabyteUnit,
  ];
  var value = math.max(bytes, 0).toDouble();
  var i = 0;
  while (value >= 1024 && i < units.length - 1) {
    value /= 1024;
    i++;
  }
  return (
    amount: NumberFormat(i == 0 ? '#,##0' : '#,##0.##', locale).format(value),
    unit: units[i],
  );
}
