import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class ProxiesSetting extends ConsumerWidget {
  const ProxiesSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final style = ref.watch(locationsStyleProvider);
    final custom = profile?.activeLocationsView != null;
    final hasPersonal = profile?.proxiesViewOverride != null;
    final managed = profile?.managedLocationsView != null;
    final readOnly = managed && !custom;
    final strings = appLocalizations;
    final showIcons = style.iconStyle == ProxiesIconStyle.icon;

    void updateProfile(Profile Function(Profile) update) {
      if (profile != null) {
        ref.read(profilesProvider.notifier).updateProfile(profile.id, update);
      }
    }

    void change(ProxiesStyle value) {
      if (readOnly || value == style) return;
      if (custom) {
        updateProfile((p) =>
            p.copyWith(proxiesViewOverride: value.copyWith(iconMap: const {})));
      } else {
        ref
            .read(proxiesStyleSettingProvider.notifier)
            .updateState((_) => value);
      }
    }

    Widget choices<T>(String label, T current, Map<T, String> options,
            ProxiesStyle Function(T) update) =>
        readOnly
            ? ListTile(title: Text(label), subtitle: Text(options[current]!))
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                          header: true,
                          child: Text(label,
                              style: context.textTheme.titleMedium)),
                      const SizedBox(height: 8),
                      ChipTheme(
                          data: ChipTheme.of(context).copyWith(
                            side: BorderSide.none,
                            backgroundColor:
                                context.colorScheme.surfaceContainerHighest,
                            selectedColor:
                                context.colorScheme.secondaryContainer,
                            labelStyle: context.textTheme.labelLarge?.copyWith(
                              color: context.colorScheme.onSurface,
                            ),
                          ),
                          child: SettingsChoices<T>(
                            value: current,
                            labels: options,
                            onChanged: (option) => change(update(option)),
                          )),
                    ]));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (managed || hasPersonal) ...[
          ProfilePreferenceSwitch(
            title: strings.customLocationsView,
            description: custom
                ? strings.customLocationsViewDesc
                : managed
                    ? strings.providerLayoutDesc
                    : strings.proxySharedLayout,
            value: custom,
            onChanged: (on) => updateProfile((p) => p.copyWith(
                  useProxiesViewOverride: on,
                  proxiesViewOverride: p.proxiesViewOverride ??
                      style.copyWith(iconMap: const {}),
                )),
          ),
        ] else
          Text(strings.proxySharedLayout,
              style: context.textTheme.bodyMedium
                  ?.copyWith(color: context.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        SettingsReveal(
            child: SettingsGroup(children: [
          choices(
              strings.locationGroupView,
              style.type,
              {
                ProxiesType.list: strings.list,
                ProxiesType.tab: strings.locationTabs,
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
              strings.locationDensity,
              style.layout,
              {
                ProxiesLayout.loose: strings.loose,
                ProxiesLayout.standard: strings.standard,
                ProxiesLayout.tight: strings.tight,
              },
              (value) => style.copyWith(layout: value)),
          SwitchListTile(
            title: Text(strings.showProxyDetails),
            subtitle: Text(strings.showProxyDetailsDesc),
            value: style.cardType != ProxyCardType.oneline,
            onChanged: readOnly
                ? null
                : (show) {
                    final previous = style.cardTypeWithDetails;
                    change(style.copyWith(
                      cardType: show
                          ? (previous == null ||
                                  previous == ProxyCardType.oneline
                              ? ProxyCardType.min
                              : previous)
                          : ProxyCardType.oneline,
                      cardTypeWithDetails: show ? null : style.cardType,
                    ));
                  },
          ),
        ])),
        SettingsReveal(
            child: style.type == ProxiesType.list
                ? Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: SettingsGroup(children: [
                      SwitchListTile(
                        key: const ValueKey('group-icons-switch'),
                        title: Text(strings.showGroupIcons),
                        value: showIcons,
                        onChanged: readOnly
                            ? null
                            : (enabled) => change(style.copyWith(
                                iconStyle: enabled
                                    ? ProxiesIconStyle.icon
                                    : ProxiesIconStyle.none)),
                      ),
                    ]))
                : const SizedBox.shrink()),
        if (style.type == ProxiesType.list && showIcons)
          Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SettingsGroup(children: [
                ListTile(
                  leading: const Icon(Icons.style_outlined),
                  title: Text(strings.groupIcons),
                  subtitle: Text(strings.groupIconsDesc),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => unawaited(showExtend(context,
                      builder: (_, type) => const _IconConfigView())),
                ),
              ])),
        if (custom)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => updateProfile((p) => p.copyWith(
                    proxiesViewOverride: null, useProxiesViewOverride: false)),
                child: Text(strings.proxyLayoutReset),
              ),
            ),
          ),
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
