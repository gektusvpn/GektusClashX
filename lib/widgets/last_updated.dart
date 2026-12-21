import 'package:flutter/material.dart';
import 'package:gektusclashx/common/common.dart';

class LastUpdated extends StatelessWidget {
  const LastUpdated(this.date,
      {super.key, required this.color, this.compact = false});

  final DateTime date;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final time = date.lastUpdateTimeDesc;
    final text = Theme.of(context).textTheme;
    final size = compact ? 14.0 : 16.0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.schedule_rounded,
          color: color,
          size: MediaQuery.textScalerOf(context).scale(size).clamp(size, 24)),
      const SizedBox(width: 4),
      Flexible(
        child: Text(time,
            semanticsLabel: '${appLocalizations.updated} $time',
            style: (compact ? text.bodySmall : text.bodyMedium)
                ?.copyWith(color: color)),
      ),
    ]);
  }
}
