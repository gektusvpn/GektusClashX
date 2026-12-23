import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:gektusclashx/common/motion.dart';

import 'tv_controls.dart';

/// A contrasting ring keeps D-pad focus distinct even on filled controls.
///
/// The wrapper does not become a focus target itself. It observes focus on the
/// interactive descendant, so buttons and InkWells keep their native actions
/// and semantics.
class TVFocusEffect extends StatefulWidget {
  const TVFocusEffect({
    super.key,
    required this.enabled,
    required this.borderRadius,
    required this.child,
    this.scrollAlignment,
    this.inset = false,
  });

  final bool enabled;
  final BorderRadiusGeometry borderRadius;
  final Widget child;
  final double? scrollAlignment;

  /// Connected rows do not leave enough space for an outer focus ring.
  final bool inset;

  @override
  State<TVFocusEffect> createState() => _TVFocusEffectState();
}

class _TVFocusEffectState extends State<TVFocusEffect> {
  bool _focused = false;

  void _handleFocusChange(bool focused) {
    if (_focused == focused) return;
    setState(() => _focused = focused);
    if (focused && widget.scrollAlignment != null) {
      revealTVFocus(context, alignment: widget.scrollAlignment!);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final colorScheme = Theme.of(context).colorScheme;
    return Focus(
      canRequestFocus: false,
      onFocusChange: _handleFocusChange,
      child: AnimatedScale(
        scale: _focused &&
                !widget.inset &&
                !MediaQuery.disableAnimationsOf(context)
            ? 1.025
            : 1,
        duration: fastEffectsDuration(context),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: fastEffectsDuration(context),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            boxShadow: _focused && !widget.inset
                ? [
                    BoxShadow(color: colorScheme.onSurface, spreadRadius: 5),
                    BoxShadow(color: colorScheme.surface, spreadRadius: 2),
                  ]
                : const [],
          ),
          foregroundDecoration: widget.inset
              ? BoxDecoration(
                  borderRadius: widget.borderRadius,
                  border: Border.all(
                    color:
                        _focused ? colorScheme.onSurface : Colors.transparent,
                    width: 3,
                  ),
                )
              : null,
          child: widget.child,
        ),
      ),
    );
  }
}

class EffectGestureDetector extends StatefulWidget {
  const EffectGestureDetector({
    super.key,
    required this.child,
    this.onLongPress,
    this.onTap,
  });
  final Widget child;
  final GestureLongPressCallback? onLongPress;
  final GestureTapCallback? onTap;

  @override
  State<EffectGestureDetector> createState() => _EffectGestureDetectorState();
}

class _EffectGestureDetectorState extends State<EffectGestureDetector> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: MediaQuery.disableAnimationsOf(context) ? 1 : _scale,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : kThemeAnimationDuration,
        curve: Curves.easeOut,
        child: GestureDetector(
          onLongPress: widget.onLongPress,
          onLongPressStart: (_) {
            setState(() {
              _scale = 0.95;
            });
          },
          onTap: widget.onTap,
          onLongPressEnd: (_) {
            setState(() {
              _scale = 1;
            });
          },
          child: widget.child,
        ),
      );
}

class CommonExpandIcon extends StatelessWidget {
  const CommonExpandIcon({
    super.key,
    this.expand = false,
  });
  final bool expand;

  @override
  Widget build(BuildContext context) => AnimatedRotation(
        turns: expand ? 0.5 : 0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: const Icon(Icons.expand_more),
      );
}

Widget proxyDecorator(
  Widget child,
  int index,
  Animation<double> animation,
) =>
    AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child!;
        final animValue = Curves.easeInOut.transform(animation.value);
        final scale = lerpDouble(1, 1.02, animValue)!;
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: child,
    );
