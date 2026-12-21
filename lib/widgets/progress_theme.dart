import 'package:flutter/material.dart';

/// Opt into Flutter's updated Material 3 progress geometry for the whole app.
const materialProgressTheme = ProgressIndicatorThemeData(
  // Required by Flutter 3.41 until the new geometry becomes the default.
  // ignore: deprecated_member_use
  year2023: false,
  // Inline spinners already have constrained 16–24 dp button/icon slots.
  circularTrackPadding: EdgeInsets.zero,
);

/// Keep the scroll viewport and its visible rows stationary during refresh.
class RefreshProgressOverlay extends StatelessWidget {
  const RefreshProgressOverlay({
    super.key,
    required this.active,
    required this.semanticsLabel,
    required this.child,
    this.value,
  });

  final bool active;
  final String semanticsLabel;
  final Widget child;
  final double? value;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (active)
            Positioned(
              top: 0,
              left: 4,
              right: 4,
              child: IgnorePointer(
                child: LinearProgressIndicator(
                  value: value,
                  semanticsLabel: semanticsLabel,
                ),
              ),
            ),
        ],
      );
}
