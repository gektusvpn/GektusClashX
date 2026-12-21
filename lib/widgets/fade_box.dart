import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:gektusclashx/common/common.dart';

class FadeBox extends StatelessWidget {
  const FadeBox({
    super.key,
    required this.child,
    this.alignment,
  });
  final Widget child;
  final Alignment? alignment;

  @override
  Widget build(BuildContext context) => PageTransitionSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        transitionBuilder: (
          child,
          animation,
          secondaryAnimation,
        ) =>
            Container(
          alignment: alignment ?? Alignment.centerLeft,
          child: FadeTransition(
            opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
            child: FadeTransition(
                opacity: ReverseAnimation(secondaryAnimation), child: child),
          ),
        ),
        child: child,
      );
}

class FadeThroughBox extends StatelessWidget {
  const FadeThroughBox(
      {super.key, required this.child, this.alignment, this.margin});
  final Widget child;
  final Alignment? alignment;
  final EdgeInsets? margin;

  @override
  Widget build(BuildContext context) => PageTransitionSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        transitionBuilder: (
          child,
          animation,
          secondaryAnimation,
        ) =>
            Container(
          margin: margin,
          alignment: alignment ?? Alignment.centerLeft,
          child: MediaQuery.disableAnimationsOf(context)
              ? FadeTransition(opacity: animation, child: child)
              : FadeThroughTransition(
                  animation: animation,
                  fillColor: Colors.transparent,
                  secondaryAnimation: secondaryAnimation,
                  child: child,
                ),
        ),
        child: child,
      );
}

class FadeScaleBox extends StatelessWidget {
  const FadeScaleBox({
    super.key,
    required this.child,
  });
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        transitionBuilder: (
          child,
          animation,
        ) =>
            Container(
          alignment: Alignment.bottomRight,
          child: MediaQuery.disableAnimationsOf(context)
              ? FadeTransition(opacity: animation, child: child)
              : FadeScaleTransition(
                  animation: animation,
                  child: child,
                ),
        ),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        child: child,
      );
}

class FadeScaleEnterBox extends StatefulWidget {
  const FadeScaleEnterBox({
    super.key,
    required this.child,
  });
  final Widget child;

  @override
  State<FadeScaleEnterBox> createState() => _FadeScaleEnterBoxState();
}

class _FadeScaleEnterBoxState extends State<FadeScaleEnterBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: commonDuration,
    );
    _animation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      unawaited(_controller.forward());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeScaleEnterTransition(
        animation: _animation,
        child: widget.child,
      );
}

class FadeScaleEnterTransition extends StatelessWidget {
  const FadeScaleEnterTransition({
    super.key,
    required this.animation,
    this.child,
  });

  final Animation<double> animation;
  final Widget? child;

  static final Animatable<double> _fadeInTransition = CurveTween(
    curve: const Interval(0.0, 0.3),
  );
  static final Animatable<double> _scaleInTransition = Tween<double>(
    begin: 0.70,
    end: 1.00,
  ).chain(CurveTween(curve: Easing.legacyDecelerate));

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fadeInTransition.animate(animation),
        child: MediaQuery.disableAnimationsOf(context)
            ? child
            : ScaleTransition(
                scale: _scaleInTransition.animate(animation),
                child: child,
              ),
      );
}
