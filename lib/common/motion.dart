import 'package:flutter/widgets.dart';

final defaultSpatialSpring =
    SpringDescription.withDampingRatio(mass: 1, stiffness: 380, ratio: 0.8);

const fastEffectsCurve = Cubic(.31, .94, .34, 1);
Duration fastEffectsDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
