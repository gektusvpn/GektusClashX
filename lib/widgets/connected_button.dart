import 'package:flutter/material.dart';

/// Only corners facing a neighbour change shape while the button is pressed.
enum ConnectedButtonPosition {
  single,
  leading,
  middle,
  trailing;

  static ConnectedButtonPosition at(int index, int length) {
    if (length == 1) return single;
    if (index == 0) return leading;
    return index == length - 1 ? trailing : middle;
  }

  static const restRadius = 8.0;
  static const pressedRadius = 4.0;

  BorderRadius radius(
    TextDirection direction, {
    required double outer,
    double inner = restRadius,
  }) =>
      BorderRadiusDirectional.horizontal(
        start:
            Radius.circular(this == leading || this == single ? outer : inner),
        end:
            Radius.circular(this == trailing || this == single ? outer : inner),
      ).resolve(direction);
}
