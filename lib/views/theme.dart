// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart';

class ThemeView extends ConsumerWidget {
  const ThemeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final managed = ref.watch(managedPaletteProvider);
    final personal = profile?.usePersonalPalette ?? false;
    final theme = ref.watch(effectiveThemeProvider);
    final strings = appLocalizations;
    final settings = ref.read(themeSettingProvider.notifier);
    final scale = theme.textScale;
    final percent = '${(scale.scale * 100).round()}%';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            SettingsGroup(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Text(strings.themeMode,
                          style: context.textTheme.titleMedium),
                      SettingsChoices<ThemeMode>(
                        value: theme.themeMode,
                        labels: {
                          ThemeMode.system: strings.auto,
                          ThemeMode.light: strings.light,
                          ThemeMode.dark: strings.dark,
                        },
                        icons: const {
                          ThemeMode.system: Icons.brightness_auto_outlined,
                          ThemeMode.light: Icons.light_mode_outlined,
                          ThemeMode.dark: Icons.dark_mode_outlined,
                        },
                        onChanged: (mode) => settings
                            .updateState((s) => s.copyWith(themeMode: mode)),
                      ),
                    ]),
              ),
            ]),
            if (profile != null && managed != null)
              ProfilePreferenceSwitch(
                title: strings.personalPalette,
                description: personal
                    ? strings.personalPaletteDesc
                    : strings.providerPaletteDesc,
                value: personal,
                onChanged: (on) => ref
                    .read(profilesProvider.notifier)
                    .updateProfile(
                        profile.id, (p) => p.copyWith(usePersonalPalette: on)),
              ),
            SettingsReveal(
                child: managed == null || personal
                    ? const _PrimaryColorItem()
                    : SettingsGroup(children: [
                        ListTile(
                          leading: const _PalettePreview(),
                          title: Text(strings.themeColor),
                          subtitle: Text([
                            Intl.message('${theme.schemeVariant.name}Scheme'),
                            if (theme.pureBlack) strings.pureBlackMode,
                          ].join(' · ')),
                        ),
                      ])),
            SettingsReveal(
                child: SettingsGroup(children: [
              SwitchListTile(
                title: Text(strings.textScale),
                value: scale.enable,
                onChanged: (on) => settings
                    .updateState((s) => s.copyWith.textScale(enable: on)),
              ),
              if (scale.enable)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(spacing: 12, children: [
                    Expanded(
                        child: SliderTheme(
                      data: _SliderDefaultsM3(context),
                      child: Slider(
                        min: minTextScale,
                        max: maxTextScale,
                        value: scale.scale,
                        semanticFormatterCallback: (value) =>
                            '${(value * 100).round()}%',
                        onChanged: (value) => settings.updateState(
                            (s) => s.copyWith.textScale(scale: value)),
                      ),
                    )),
                    Text(percent, style: context.textTheme.titleMedium),
                  ]),
                ),
            ])),
          ]),
    );
  }
}

class _PalettePreview extends StatelessWidget {
  const _PalettePreview({this.system = false, this.scheme});
  final ColorScheme? scheme;
  final bool system;

  @override
  Widget build(BuildContext context) {
    final colors = scheme ?? context.colorScheme;
    return SizedBox.square(
      dimension: 40,
      child: ClipOval(
          child: Stack(fit: StackFit.expand, children: [
        Column(children: [
          Expanded(
              child: ColoredBox(
                  color: colors.primary, child: const SizedBox.expand())),
          Expanded(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Expanded(child: ColoredBox(color: colors.secondaryContainer)),
                Expanded(child: ColoredBox(color: colors.tertiaryContainer)),
              ])),
        ]),
        if (system)
          Center(
              child: CircleAvatar(
            radius: 12,
            backgroundColor: colors.surface,
            child:
                Icon(Icons.colorize_rounded, color: colors.onSurface, size: 18),
          )),
      ])),
    );
  }
}

class _PrimaryColorItem extends ConsumerStatefulWidget {
  const _PrimaryColorItem();

  @override
  ConsumerState<_PrimaryColorItem> createState() => _PrimaryColorItemState();
}

class _PrimaryColorItemState extends ConsumerState<_PrimaryColorItem> {
  Future<void> _handleReset() async {
    final res = await globalState.showMessage(
      message: TextSpan(
        text: appLocalizations.resetTip,
      ),
    );
    if (!mounted || res != true) {
      return;
    }
    ref.read(themeSettingProvider.notifier).updateState(
          (state) => state.copyWith(
            primaryColors: defaultPrimaryColors,
            primaryColor: defaultPrimaryColor,
            schemeVariant: DynamicSchemeVariant.tonalSpot,
          ),
        );
  }

  Future<void> _handleDel(int color) async {
    final res = await globalState.showMessage(
      message: TextSpan(
        text: appLocalizations.deleteTip(
          '${appLocalizations.color.toLowerCase()} ${Color(color).hex}',
        ),
      ),
    );
    if (!mounted || res != true) {
      return;
    }
    ref.read(themeSettingProvider.notifier).updateState(
      (state) {
        final newPrimaryColors = List<int>.from(state.primaryColors)
          ..remove(color);
        var newPrimaryColor = state.primaryColor;
        if (state.primaryColor == color) {
          if (newPrimaryColors.contains(defaultPrimaryColor)) {
            newPrimaryColor = defaultPrimaryColor;
          } else {
            newPrimaryColor = null;
          }
        }
        return state.copyWith(
          primaryColors: newPrimaryColors,
          primaryColor: newPrimaryColor,
        );
      },
    );
  }

  Future<void> _handleAdd() async {
    final res = await globalState.showCommonDialog<int>(
      child: const _PaletteDialog(),
    );
    if (!mounted || res == null) {
      return;
    }
    final isExists = ref.read(
      themeSettingProvider.select((state) => state.primaryColors.contains(res)),
    );
    if (isExists) {
      await context.showNotifier(
        appLocalizations.existsTip(
          appLocalizations.colorSchemes,
        ),
      );
      return;
    }
    ref.read(themeSettingProvider.notifier).updateState(
          (state) => state.copyWith(
            primaryColor: res,
            primaryColors: List.from(
              state.primaryColors,
            )..add(res),
          ),
        );
  }

  Future<void> _handleChangeSchemeVariant() async {
    final theme = ref.read(themeSettingProvider);
    final brightness = Theme.of(context).brightness;
    final seed = theme.primaryColor == null
        ? systemSeedColor(brightness)
        : Color(theme.primaryColor!);
    final value = await globalState.showCommonDialog<DynamicSchemeVariant>(
      child: OptionsDialog<DynamicSchemeVariant>(
        title: appLocalizations.colorSchemes,
        options: DynamicSchemeVariant.values,
        textBuilder: (item) => Intl.message("${item.name}Scheme"),
        value: theme.schemeVariant,
        trailingBuilder: (variant) => _PalettePreview(
            scheme: ColorScheme.fromSeed(
                seedColor: seed,
                brightness: brightness,
                dynamicSchemeVariant: variant)),
      ),
    );
    if (!mounted || value == null) {
      return;
    }
    ref.read(themeSettingProvider.notifier).updateState(
          (state) => state.copyWith(
            schemeVariant: value,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeSettingProvider);
    final strings = appLocalizations;
    final canReset = theme.primaryColor != defaultPrimaryColor ||
        theme.schemeVariant != DynamicSchemeVariant.tonalSpot ||
        !intListEquality.equals(theme.primaryColors, defaultPrimaryColors);
    return SettingsGroup(children: [
      ListTile(
        title: Text(strings.colorSchemes),
        subtitle: Text(Intl.message('${theme.schemeVariant.name}Scheme')),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: _handleChangeSchemeVariant,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Row(children: [
                Expanded(
                    child: Text(strings.themeColor,
                        style: context.textTheme.titleMedium)),
                IconButton(
                    tooltip: strings.deleteSelectedColor,
                    onPressed: theme.primaryColors.contains(theme.primaryColor)
                        ? () => _handleDel(theme.primaryColor!)
                        : null,
                    icon: const Icon(Icons.delete_outline_rounded)),
                if (canReset)
                  IconButton(
                      tooltip: strings.reset,
                      onPressed: _handleReset,
                      icon: const Icon(Icons.restart_alt_rounded)),
              ]),
              SizedBox(
                  width: double.infinity,
                  child: Wrap(
                      alignment: MediaQuery.sizeOf(context).width >= 600 &&
                              !(ref.watch(isAndroidTVProvider).valueOrNull ??
                                  false)
                          ? WrapAlignment.center
                          : WrapAlignment.start,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final color in [null, ...theme.primaryColors])
                          _swatch(context, color, color == theme.primaryColor),
                        IconButton.filledTonal(
                          constraints: const BoxConstraints.tightFor(
                              width: 52, height: 52),
                          tooltip: strings.add,
                          onPressed: _handleAdd,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ])),
            ]),
      ),
      SwitchListTile(
        title: Text(strings.pureBlackMode),
        value: theme.pureBlack,
        onChanged: (on) => ref
            .read(themeSettingProvider.notifier)
            .updateState((s) => s.copyWith(pureBlack: on)),
      ),
    ]);
  }

  Widget _swatch(BuildContext context, int? value, bool selected) {
    final seed = value == null ? null : Color(value);
    final label = seed?.hex ?? appLocalizations.system;
    return Tooltip(
        message: label,
        // Keep touch long-press available for the delete confirmation.
        triggerMode: TooltipTriggerMode.manual,
        excludeFromSemantics: true,
        child: Semantics(
          label: label,
          button: true,
          selected: selected,
          child: Material(
            color: selected
                ? context.colorScheme.secondaryContainer
                : Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              customBorder: const CircleBorder(),
              onTap: () => ref
                  .read(themeSettingProvider.notifier)
                  .updateState((s) => s.copyWith(primaryColor: value)),
              onLongPress: value == null ? null : () => _handleDel(value),
              onSecondaryTap: value == null ? null : () => _handleDel(value),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Stack(clipBehavior: Clip.none, children: [
                  PrimaryColorBox(
                    primaryColor: seed,
                    child: _PalettePreview(system: value == null),
                  ),
                  PositionedDirectional(
                    bottom: -4,
                    end: -4,
                    child: AnimatedSwitcher(
                      duration: settingsEffectsDuration(context),
                      switchInCurve: settingsEffectsCurve,
                      child: selected
                          ? CircleAvatar(
                              radius: 10,
                              backgroundColor: context.colorScheme.primary,
                              child: Icon(Icons.check_rounded,
                                  size: 16,
                                  color: context.colorScheme.onPrimary))
                          : const SizedBox.square(dimension: 20),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ));
  }
}

class _PaletteDialog extends StatefulWidget {
  const _PaletteDialog();

  @override
  State<_PaletteDialog> createState() => _PaletteDialogState();
}

class _PaletteDialogState extends State<_PaletteDialog> {
  final _controller = ValueNotifier<Color>(const Color(defaultPrimaryColor));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CommonDialog(
        title: appLocalizations.palette,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Text(appLocalizations.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(_controller.value.toARGB32());
            },
            child: Text(appLocalizations.confirm),
          ),
        ],
        child: Column(
          children: [
            const SizedBox(
              height: 8,
            ),
            SizedBox(
              width: 250,
              height: 250,
              child: Palette(
                controller: _controller,
              ),
            ),
            const SizedBox(
              height: 24,
            ),
            ValueListenableBuilder(
              valueListenable: _controller,
              builder: (_, color, __) => Chip(
                avatar: CircleAvatar(backgroundColor: color),
                label: Text(color.hex),
              ),
            ),
          ],
        ),
      );
}

class _SliderDefaultsM3 extends SliderThemeData {
  _SliderDefaultsM3(this.context) : super(trackHeight: 16.0);

  final BuildContext context;
  late final ColorScheme _colors = Theme.of(context).colorScheme;

  @override
  Color? get activeTrackColor => _colors.primary;

  @override
  Color? get inactiveTrackColor => _colors.secondaryContainer;

  @override
  Color? get secondaryActiveTrackColor => _colors.primary.withOpacity(0.54);

  @override
  Color? get disabledActiveTrackColor => _colors.onSurface.withOpacity(0.38);

  @override
  Color? get disabledInactiveTrackColor => _colors.onSurface.withOpacity(0.12);

  @override
  Color? get disabledSecondaryActiveTrackColor =>
      _colors.onSurface.withOpacity(0.38);

  @override
  Color? get activeTickMarkColor => _colors.onPrimary.withOpacity(1.0);

  @override
  Color? get inactiveTickMarkColor =>
      _colors.onSecondaryContainer.withOpacity(1.0);

  @override
  Color? get disabledActiveTickMarkColor => _colors.onInverseSurface;

  @override
  Color? get disabledInactiveTickMarkColor => _colors.onSurface;

  @override
  Color? get thumbColor => _colors.primary;

  @override
  Color? get disabledThumbColor => _colors.onSurface.withOpacity(0.38);

  @override
  Color? get overlayColor => WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.dragged)) {
          return _colors.primary.withOpacity(0.1);
        }
        if (states.contains(WidgetState.hovered)) {
          return _colors.primary.withOpacity(0.08);
        }
        if (states.contains(WidgetState.focused)) {
          return _colors.primary.withOpacity(0.1);
        }

        return Colors.transparent;
      });

  @override
  TextStyle? get valueIndicatorTextStyle =>
      Theme.of(context).textTheme.labelLarge!.copyWith(
            color: _colors.onInverseSurface,
          );

  @override
  Color? get valueIndicatorColor => _colors.inverseSurface;

  @override
  SliderComponentShape? get valueIndicatorShape =>
      const RoundedRectSliderValueIndicatorShape();

  @override
  SliderComponentShape? get thumbShape => const HandleThumbShape();

  @override
  SliderTrackShape? get trackShape => const GappedSliderTrackShape();

  @override
  SliderComponentShape? get overlayShape => const RoundSliderOverlayShape();

  @override
  SliderTickMarkShape? get tickMarkShape =>
      const RoundSliderTickMarkShape(tickMarkRadius: 4.0 / 2);

  @override
  WidgetStateProperty<Size?>? get thumbSize =>
      WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return const Size(4.0, 44.0);
        }
        if (states.contains(WidgetState.hovered)) {
          return const Size(4.0, 44.0);
        }
        if (states.contains(WidgetState.focused)) {
          return const Size(2.0, 44.0);
        }
        if (states.contains(WidgetState.pressed)) {
          return const Size(2.0, 44.0);
        }
        return const Size(4.0, 44.0);
      });

  @override
  double? get trackGap => 6.0;
}
