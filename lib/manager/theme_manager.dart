import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/constant.dart';
import 'package:gektusclashx/common/measure.dart';
import 'package:gektusclashx/common/theme.dart';
import 'package:gektusclashx/models/config.dart';
import 'package:gektusclashx/providers/automatic_motion.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/state.dart';

class ThemeManager extends ConsumerWidget {
  const ThemeManager({
    super.key,
    required this.child,
  });
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textScale = ref.watch(
      themeSettingProvider.select((state) => state.textScale),
    );
    final mode = ref.watch(appSettingProvider.select((s) => s.motionMode));
    final reduceMotion = mode == AppMotionMode.reduced ||
        (mode == AppMotionMode.automatic &&
            (ref.watch(automaticReducedMotionProvider).valueOrNull ?? false));
    final mediaQuery = MediaQuery.of(context);
    final scaler = textScale.enable
        ? TextScaler.linear(textScale.scale.clamp(minTextScale, maxTextScale))
        : mediaQuery.textScaler;
    final padding = mediaQuery.padding;
    final height = mediaQuery.size.height;
    final bodySize = Theme.of(context).textTheme.bodyMedium?.fontSize ?? 14;
    globalState.measure = Measure.of(context, scaler);
    globalState.theme =
        CommonTheme.of(context, scaler.scale(bodySize) / bodySize);
    return MediaQuery(
      data: mediaQuery.copyWith(
        textScaler: scaler,
        disableAnimations: mediaQuery.disableAnimations || reduceMotion,
        padding: padding.copyWith(
          top: padding.top > height * 0.3 ? 20.0 : padding.top,
        ),
      ),
      child: LayoutBuilder(
        builder: (_, container) {
          globalState.appController.updateViewSize(
            Size(
              container.maxWidth,
              container.maxHeight,
            ),
          );
          return child;
        },
      ),
    );
  }
}
