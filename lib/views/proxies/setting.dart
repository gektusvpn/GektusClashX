import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class ProxiesSetting extends ConsumerWidget {
  const ProxiesSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final style = ref.watch(locationsStyleProvider);
    final custom = profile?.proxiesViewOverride != null;
    final managed = profile?.managedLocationsView != null;
    final strings = appLocalizations;
    final colors = context.colorScheme;

    void saveForProfile(ProxiesStyle? value) {
      if (profile == null) return;
      ref.read(profilesProvider.notifier).updateProfile(
          profile.id,
          (current) => current.copyWith(
              proxiesViewOverride: value?.copyWith(iconMap: const {})));
    }

    void change(ProxiesStyle value) {
      if (value == style) return;
      if (managed || custom) {
        saveForProfile(value);
      } else {
        ref
            .read(proxiesStyleSettingProvider.notifier)
            .updateState((_) => value);
      }
    }

    Widget choices<T>(String label, T current, Map<T, String> options,
            ProxiesStyle Function(T) update) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(
              header: true,
              child: Text(label, style: context.textTheme.titleMedium)),
          const SizedBox(height: 4),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final option in options.entries)
              ChoiceChip(
                label: Text(option.value),
                selected: option.key == current,
                showCheckmark: true,
                onSelected: (selected) {
                  if (selected) change(update(option.key));
                },
              ),
          ]),
          const SizedBox(height: 16),
        ]);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (managed || custom) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(strings.customLocationsView),
            subtitle: Text(strings.customLocationsViewDesc),
            value: custom,
            onChanged: (on) => saveForProfile(on ? style : null),
          ),
          const SizedBox(height: 16),
        ],
        choices(
            strings.style,
            style.type,
            {
              ProxiesType.list: strings.list,
              ProxiesType.tab: strings.tab,
            },
            (value) => style.copyWith(type: value)),
        choices(
            strings.sort,
            style.sortType,
            {
              ProxiesSortType.none: strings.defaultText,
              ProxiesSortType.delay: strings.delay,
              ProxiesSortType.name: strings.name,
            },
            (value) => style.copyWith(sortType: value)),
        choices(
            strings.layout,
            style.layout,
            {
              ProxiesLayout.loose: strings.loose,
              ProxiesLayout.standard: strings.standard,
              ProxiesLayout.tight: strings.tight,
            },
            (value) => style.copyWith(layout: value)),
        choices(
            strings.size,
            style.cardType,
            {
              ProxyCardType.expand: strings.expand,
              ProxyCardType.shrink: strings.shrink,
              ProxyCardType.min: strings.min,
              ProxyCardType.oneline: strings.oneline,
            },
            (value) => style.copyWith(cardType: value)),
        if (style.type == ProxiesType.list) ...[
          choices(
              strings.iconStyle,
              style.iconStyle,
              {
                ProxiesIconStyle.none: strings.noIcon,
                ProxiesIconStyle.icon: strings.showGroupIcons,
              },
              (value) => style.copyWith(iconStyle: value)),
          if (style.iconStyle == ProxiesIconStyle.icon)
            Material(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.style_outlined),
                title: Text(strings.groupIcons),
                subtitle: Text(strings.groupIconsDesc),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => unawaited(showExtend(context,
                    builder: (_, type) => const _IconConfigView())),
              ),
            ),
        ]
      ]),
    );
  }
}

class _IconConfigView extends ConsumerWidget {
  const _IconConfigView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iconMap = ref.watch(proxiesStyleSettingProvider.select(
      (state) => state.iconMap,
    ));
    return CommonScaffold(
      disableBackground: true,
      title: appLocalizations.groupIcons,
      body: MapInputPage(
        title: appLocalizations.groupIcons,
        map: iconMap,
        keyLabel: appLocalizations.regExp,
        valueLabel: appLocalizations.icon,
        titleBuilder: (item) => Text(item.key),
        leadingBuilder: (item) => Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: CommonTargetIcon(
            src: item.value,
            size: 42,
          ),
        ),
        subtitleBuilder: (item) => Text(
          item.value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onChange: (value) {
          ref.read(proxiesStyleSettingProvider.notifier).updateState(
                (state) => state.copyWith(
                  iconMap: value,
                ),
              );
        },
      ),
    );
  }
}
