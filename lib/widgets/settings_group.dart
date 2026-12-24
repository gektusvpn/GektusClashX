import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:gektusclashx/common/motion.dart';
import 'package:gektusclashx/widgets/connected_button.dart';

const settingsEffectsCurve = fastEffectsCurve;
Duration settingsEffectsDuration(BuildContext context) =>
    fastEffectsDuration(context);

/// Anchor the controlling switch while its dependent settings change height.
class SettingsReveal extends StatelessWidget {
  const SettingsReveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
        alignment: Alignment.topCenter,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 500),
        curve: const Cubic(.38, 1.21, .22, 1),
        child: child,
      );
}

BorderRadius settingsRowRadius(int index, int count) => BorderRadius.vertical(
      top: Radius.circular(index == 0 ? 20 : 4),
      bottom: Radius.circular(index == count - 1 ? 20 : 4),
    );

/// Constrain individual forms without shrinking the scrollable viewport.
class SettingsList extends StatelessWidget {
  const SettingsList({
    super.key,
    required this.children,
    this.maxWidth = 760,
  });

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, bounds) {
          final inset = math.max(
            bounds.maxWidth >= 600 ? 24.0 : 16.0,
            (bounds.maxWidth - maxWidth) / 2 + 16,
          );
          return ListView(
            padding: EdgeInsets.fromLTRB(inset, 16, inset, 24),
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: 16),
                child,
              ],
            ],
          );
        },
      );
}

class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Semantics(
          header: true,
          child: Text(title,
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.primary)),
        ),
      ),
      child,
    ]);
  }
}

/// Contained rows share an outline and keep individual focus/ink boundaries.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          for (final (index, child) in children.indexed)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: settingsRowRadius(index, children.length),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
        ],
      );
}

class ProfilePreferenceSwitch extends StatelessWidget {
  const ProfilePreferenceSwitch({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = value ? colors.onPrimaryContainer : colors.onSurface;
    return Material(
      color: value ? colors.primaryContainer : colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(20, 8, 12, 8),
        title: Text(title,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: foreground, fontWeight: FontWeight.w600)),
        subtitle: Text(description,
            style: theme.textTheme.bodyMedium?.copyWith(
                color: value ? foreground : colors.onSurfaceVariant)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

/// Single-choice controls share a row when every localized label fits.
/// Fall back to wrapping chips rather than clipping large or translated text.
class SettingsChoices<T> extends StatelessWidget {
  const SettingsChoices({
    super.key,
    required this.value,
    required this.labels,
    required this.onChanged,
    this.icons = const {},
    this.inlineIcons = false,
  });

  final T value;
  final Map<T, String> labels;
  final ValueChanged<T> onChanged;
  final Map<T, IconData> icons;
  final bool inlineIcons;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style =
        theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600);
    final painter = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context));
    final widths = <T, double>{};
    for (final entry in labels.entries) {
      painter
        ..text = TextSpan(text: entry.value, style: style)
        ..layout();
      widths[entry.key] =
          (painter.width.ceilToDouble() + (inlineIcons ? 56 : 16))
              .clamp(48, double.infinity);
    }
    painter.dispose();
    final total =
        widths.values.reduce((a, b) => a + b) + 2 * (labels.length - 1);
    return LayoutBuilder(builder: (context, constraints) {
      if (total > constraints.maxWidth) {
        return Wrap(spacing: 8, runSpacing: 4, children: [
          for (final entry in labels.entries)
            ChoiceChip(
              mouseCursor: WidgetStateMouseCursor.clickable,
              label: Text(entry.value),
              selected: entry.key == value,
              showCheckmark: true,
              onSelected: (on) {
                if (on) onChanged(entry.key);
              },
            ),
        ]);
      }
      final extra = constraints.hasBoundedWidth && !inlineIcons
          ? (constraints.maxWidth - total) / labels.length
          : 0.0;
      return Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: [
        for (final (index, entry) in labels.entries.indexed)
          SizedBox(
            width: widths[entry.key]! + extra,
            child: _ChoiceButton(
              position: ConnectedButtonPosition.at(index, labels.length),
              selected: entry.key == value,
              icon: icons[entry.key],
              inlineIcons: inlineIcons,
              label: entry.value,
              onPressed: () => onChanged(entry.key),
            ),
          ),
      ]);
    });
  }
}

class _ChoiceButton extends StatefulWidget {
  const _ChoiceButton(
      {required this.position,
      required this.selected,
      required this.label,
      required this.icon,
      required this.inlineIcons,
      required this.onPressed});

  final ConnectedButtonPosition position;
  final bool selected;
  final String label;
  final IconData? icon;
  final bool inlineIcons;
  final VoidCallback onPressed;

  @override
  State<_ChoiceButton> createState() => _ChoiceButtonState();
}

class _ChoiceButtonState extends State<_ChoiceButton>
    with SingleTickerProviderStateMixin {
  static final _spring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 800, ratio: .6);
  final _states = WidgetStatesController();
  late final AnimationController _radius;

  double get _outer => widget.inlineIcons
      ? 20
      : widget.icon == null
          ? 24
          : 32;
  double get _rest =>
      widget.selected ? _outer : ConnectedButtonPosition.restRadius;

  @override
  void initState() {
    super.initState();
    _radius = AnimationController.unbounded(vsync: this, value: _rest);
    _states.addListener(_updateShape);
  }

  @override
  void didUpdateWidget(_ChoiceButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected ||
        widget.inlineIcons != oldWidget.inlineIcons ||
        widget.icon != oldWidget.icon) {
      _updateShape();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _radius.value = _rest;
  }

  void _updateShape() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _radius.value = _rest;
      return;
    }
    final target = _states.value.contains(WidgetState.pressed)
        ? ConnectedButtonPosition.pressedRadius
        : _rest;
    if (_radius.value == target && !_radius.isAnimating) return;
    unawaited(_radius.animateWith(SpringSimulation(
        _spring, _radius.value, target, _radius.velocity,
        snapToEnd: true)));
  }

  @override
  void dispose() {
    _states.dispose();
    _radius.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: widget.selected,
      inMutuallyExclusiveGroup: true,
      child: AnimatedBuilder(
        animation: _radius,
        builder: (context, child) => FilledButton(
          statesController: _states,
          style: FilledButton.styleFrom(
            minimumSize: Size(48, widget.inlineIcons ? 40 : 48),
            enabledMouseCursor: SystemMouseCursors.click,
            visualDensity: VisualDensity.standard,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            backgroundColor: widget.selected
                ? colors.secondaryContainer
                : colors.surfaceContainerHighest,
            foregroundColor: widget.selected
                ? colors.onSecondaryContainer
                : colors.onSurface,
            shape: RoundedRectangleBorder(
                borderRadius: widget.position.radius(Directionality.of(context),
                    outer: _outer, inner: _radius.value.clamp(0, _outer))),
            animationDuration: Duration.zero,
          ),
          onPressed: widget.onPressed,
          child: child,
        ),
        child: Flex(
            direction: widget.inlineIcons ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            spacing: widget.inlineIcons ? 8 : 4,
            children: [
              if (widget.icon case final icon?)
                Icon(widget.selected ? Icons.check_rounded : icon, size: 20),
              Text(widget.label,
                  style: widget.selected
                      ? const TextStyle(fontWeight: FontWeight.w600)
                      : null),
            ]),
      ),
    );
  }
}
