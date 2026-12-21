import 'package:flutter/material.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/widgets/fade_box.dart';

import 'text.dart';

class Info {
  const Info({
    required this.label,
    this.iconData,
  });
  final String label;
  final IconData? iconData;
}

class InfoHeader extends StatelessWidget {
  const InfoHeader({
    super.key,
    required this.info,
    this.padding,
    List<Widget>? actions,
  }) : actions = actions ?? const [];
  final Info info;
  final List<Widget> actions;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding ?? baseInfoEdgeInsets,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              flex: 1,
              child: Row(
                mainAxisSize: MainAxisSize.max,
                children: [
                  if (info.iconData != null) ...[
                    Icon(
                      info.iconData,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(
                      width: 8,
                    ),
                  ],
                  Flexible(
                    flex: 1,
                    child: TooltipText(
                      text: Text(
                        info.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              width: 8,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ...actions,
              ],
            ),
          ],
        ),
      );
}

class CommonCard extends StatelessWidget {
  const CommonCard({
    super.key,
    bool? isSelected,
    this.isPending = false,
    this.menuOpen = false,
    this.expressiveSelection = false,
    this.type = CommonCardType.plain,
    this.onPressed,
    this.mouseCursor,
    this.selectWidget,
    this.radius = 12,
    required this.child,
    this.padding,
    this.enterAnimated = false,
    this.info,
  }) : isSelected = isSelected ?? false;

  final bool enterAnimated;
  final bool isSelected;
  final bool isPending;
  final bool menuOpen;
  final bool expressiveSelection;
  final void Function()? onPressed;
  final Widget? selectWidget;
  final Widget child;
  final EdgeInsets? padding;
  final Info? info;
  final CommonCardType type;
  final MouseCursor? mouseCursor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    var childWidget = child;

    if (info != null) {
      childWidget = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InfoHeader(
            padding: baseInfoEdgeInsets.copyWith(
              bottom: 0,
            ),
            info: info!,
          ),
          Flexible(
            flex: 1,
            child: child,
          ),
        ],
      );
    }

    if (selectWidget != null && isSelected) {
      childWidget = Stack(
        children: [childWidget, Positioned.fill(child: selectWidget!)],
      );
    }

    final colors = context.colorScheme;
    final filled = type == CommonCardType.filled;
    final foreground =
        isSelected ? colors.onSecondaryContainer : colors.onSurface;
    final background = isSelected
        ? colors.secondaryContainer
        : filled
            ? colors.surfaceContainer
            : colors.surfaceContainerLow;
    final style = ButtonStyle(
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      mouseCursor: mouseCursor == null
          ? null
          : WidgetStatePropertyAll(
              onPressed != null ? mouseCursor : SystemMouseCursors.basic),
      elevation: const WidgetStatePropertyAll(0),
      animationDuration:
          MediaQuery.disableAnimationsOf(context) ? Duration.zero : null,
      shape: WidgetStateProperty.resolveWith((states) {
        final pressed =
            expressiveSelection && states.contains(WidgetState.pressed);
        return RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(pressed ? 8 : radius));
      }),
      iconColor:
          WidgetStatePropertyAll(isSelected ? foreground : colors.primary),
      iconSize: const WidgetStatePropertyAll(20),
      backgroundColor: WidgetStatePropertyAll(isPending
          ? Color.alphaBlend(foreground.withValues(alpha: 0.10), background)
          : background),
      foregroundColor: WidgetStatePropertyAll(foreground),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.pressed)) {
          return foreground.withValues(alpha: 0.10);
        }
        if (states.contains(WidgetState.hovered)) {
          return foreground.withValues(alpha: 0.08);
        }
        return null;
      }),
      side: WidgetStateProperty.resolveWith((states) {
        if (menuOpen) return BorderSide(color: colors.tertiary, width: 2);
        if (isPending || states.contains(WidgetState.focused)) {
          return BorderSide(color: colors.primary, width: 2);
        }
        if (filled) return BorderSide.none;
        return BorderSide(
            width: isSelected && expressiveSelection ? 2 : 1,
            color: isSelected ? colors.primary : colors.outlineVariant);
      }),
    );
    final card = filled
        ? FilledButton(
            clipBehavior: Clip.antiAlias,
            style: style,
            onPressed: onPressed,
            child: childWidget,
          )
        : OutlinedButton(
            clipBehavior: Clip.antiAlias,
            style: style,
            onPressed: onPressed,
            child: childWidget,
          );

    return switch (enterAnimated) {
      true => FadeScaleEnterBox(
          child: card,
        ),
      false => card,
    };
  }
}

class SelectIcon extends StatelessWidget {
  const SelectIcon({super.key});

  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.inversePrimary,
        shape: const CircleBorder(),
        child: Container(
          padding: const EdgeInsets.all(4),
          child: const Icon(
            Icons.check,
            size: 16,
          ),
        ),
      );
}

class SettingsBlock extends StatelessWidget {
  const SettingsBlock({
    super.key,
    required this.title,
    required this.settings,
  });
  final String title;
  final List<Widget> settings;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            InfoHeader(
              info: Info(
                label: title,
              ),
            ),
            Card(
              color:
                  context.colorScheme.surfaceContainer.withValues(alpha: 0.85),
              child: Column(
                children: settings,
              ),
            ),
          ],
        ),
      );
}
