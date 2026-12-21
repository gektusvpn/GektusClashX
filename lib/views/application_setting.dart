import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/lib.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/models/config.dart';
import 'package:gektusclashx/plugins/app.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/providers/state.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:path/path.dart';

class OpenLogsFolderItem extends ConsumerWidget {
  const OpenLogsFolderItem({super.key});

  Future<void> _openLogsFolder() async {
    try {
      final homePath = await appPath.homeDirPath;
      final logsPath = join(homePath, 'logs');
      final logsDir = Directory(logsPath);

      // Create logs directory if it doesn't exist
      if (!await logsDir.exists()) {
        await logsDir.create(recursive: true);
      }

      // Open the folder based on platform
      if (Platform.isWindows) {
        await Process.run('explorer', [logsPath]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [logsPath]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [logsPath]);
      }
    } catch (e) {
      commonPrint.log('Failed to open logs folder: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListItem(
        title: Text(appLocalizations.openLogsFolder),
        leading: const Icon(Icons.folder_open),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: _openLogsFolder,
      );
}

class ResetAppItem extends ConsumerWidget {
  const ResetAppItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListItem(
        title: Text(
          appLocalizations.clearData,
          style: TextStyle(
            color: context.colorScheme.error,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: Icon(
          Icons.delete_forever,
          color: context.colorScheme.error,
        ),
        onTap: () async {
          final res = await globalState.showMessage(
            title: appLocalizations.clearData,
            message: TextSpan(
              text: appLocalizations.clearDataTip,
              style: TextStyle(
                color: context.colorScheme.onSurface,
              ),
            ),
          );
          if (res == true) {
            await globalState.appController.handleClear();
            system.exit();
          }
        },
      );
}

class OverrideProviderSettingsItem extends ConsumerWidget {
  const OverrideProviderSettingsItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final overrideProviderSettings = ref.watch(
      appSettingProvider.select((state) => state.overrideProviderSettings),
    );
    return ProfilePreferenceSwitch(
      title: appLocalizations.overrideProviderSettings,
      description: overrideProviderSettings
          ? appLocalizations.overrideProviderSettingsDesc
          : appLocalizations.managedByProvider,
      value: overrideProviderSettings,
      onChanged: (value) => ref.read(appSettingProvider.notifier).updateState(
            (state) => state.copyWith(overrideProviderSettings: value),
          ),
    );
  }
}

class CloseConnectionsItem extends ConsumerWidget {
  const CloseConnectionsItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final closeConnections = ref.watch(
      effectiveAppSettingProvider.select((state) => state.closeConnections),
    );
    final isEnabled = !ref
        .watch(settingManagedProvider(SubscriptionSetting.closeConnections));
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: ListItem.switchItem(
        title: Text(appLocalizations.autoCloseConnections),
        subtitle: Text(appLocalizations.autoCloseConnectionsDesc),
        delegate: SwitchDelegate(
          value: closeConnections,
          onChanged: isEnabled
              ? (value) async {
                  ref.read(appSettingProvider.notifier).updateState(
                        (state) => state.copyWith(
                          closeConnections: value,
                        ),
                      );
                }
              : null,
        ),
      ),
    );
  }
}

class UsageItem extends ConsumerWidget {
  const UsageItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final onlyStatisticsProxy = ref.watch(
      appSettingProvider.select((state) => state.onlyStatisticsProxy),
    );
    return ListItem.switchItem(
      title: Text(appLocalizations.onlyStatisticsProxy),
      subtitle: Text(appLocalizations.onlyStatisticsProxyDesc),
      delegate: SwitchDelegate(
        value: onlyStatisticsProxy,
        onChanged: (bool value) async {
          ref.read(appSettingProvider.notifier).updateState(
                (state) => state.copyWith(
                  onlyStatisticsProxy: value,
                ),
              );
        },
      ),
    );
  }
}

class CrashlyticsItem extends ConsumerWidget {
  const CrashlyticsItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final crashlytics = ref.watch(
      appSettingProvider.select((state) => state.crashlytics),
    );
    return ListItem.switchItem(
      title: Text(appLocalizations.crashlytics),
      subtitle: Text(appLocalizations.crashlyticsDesc),
      delegate: SwitchDelegate(
        value: crashlytics,
        onChanged: (bool value) async {
          ref.read(appSettingProvider.notifier).updateState(
                (state) => state.copyWith(
                  crashlytics: value,
                ),
              );
          await clashLib?.setCrashlytics(value);
        },
      ),
    );
  }
}

class MinimizeItem extends ConsumerWidget {
  const MinimizeItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minimizeOnExit = ref.watch(
      effectiveAppSettingProvider.select((state) => state.minimizeOnExit),
    );
    final isEnabled =
        !ref.watch(settingManagedProvider(SubscriptionSetting.minimizeOnExit));
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: ListItem.switchItem(
        title: Text(appLocalizations.minimizeOnExit),
        subtitle: Text(appLocalizations.minimizeOnExitDesc),
        delegate: SwitchDelegate(
          value: minimizeOnExit,
          onChanged: isEnabled
              ? (bool value) {
                  ref.read(appSettingProvider.notifier).updateState(
                        (state) => state.copyWith(
                          minimizeOnExit: value,
                        ),
                      );
                }
              : null,
        ),
      ),
    );
  }
}

class AutoLaunchItem extends ConsumerWidget {
  const AutoLaunchItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final autoLaunch = ref.watch(
      effectiveAppSettingProvider.select((state) => state.autoLaunch),
    );
    final isEnabled =
        !ref.watch(settingManagedProvider(SubscriptionSetting.autoLaunch));
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: ListItem.switchItem(
        title: Text(appLocalizations.autoLaunch),
        subtitle: Text(appLocalizations.autoLaunchDesc),
        delegate: SwitchDelegate(
          value: autoLaunch,
          onChanged: isEnabled
              ? (bool value) {
                  ref.read(appSettingProvider.notifier).updateState(
                        (state) => state.copyWith(
                          autoLaunch: value,
                        ),
                      );
                }
              : null,
        ),
      ),
    );
  }
}

class SilentLaunchItem extends ConsumerWidget {
  const SilentLaunchItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final silentLaunch = ref.watch(
      effectiveAppSettingProvider.select((state) => state.silentLaunch),
    );
    final isEnabled =
        !ref.watch(settingManagedProvider(SubscriptionSetting.silentLaunch));
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: ListItem.switchItem(
        title: Text(appLocalizations.silentLaunch),
        subtitle: Text(appLocalizations.silentLaunchDesc),
        delegate: SwitchDelegate(
          value: silentLaunch,
          onChanged: isEnabled
              ? (bool value) {
                  ref.read(appSettingProvider.notifier).updateState(
                        (state) => state.copyWith(
                          silentLaunch: value,
                        ),
                      );
                }
              : null,
        ),
      ),
    );
  }
}

class AutoRunItem extends ConsumerWidget {
  const AutoRunItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final autoRun = ref.watch(
      effectiveAppSettingProvider.select((state) => state.autoRun),
    );
    final isEnabled =
        !ref.watch(settingManagedProvider(SubscriptionSetting.autoRun));
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: ListItem.switchItem(
        title: Text(appLocalizations.autoRun),
        subtitle: Text(appLocalizations.autoRunDesc),
        delegate: SwitchDelegate(
          value: autoRun,
          onChanged: isEnabled
              ? (bool value) {
                  ref.read(appSettingProvider.notifier).updateState(
                        (state) => state.copyWith(
                          autoRun: value,
                        ),
                      );
                }
              : null,
        ),
      ),
    );
  }
}

class HiddenItem extends ConsumerWidget {
  const HiddenItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(
      appSettingProvider.select((state) => state.hidden),
    );
    return ListItem.switchItem(
      title: Text(appLocalizations.exclude),
      subtitle: Text(appLocalizations.excludeDesc),
      delegate: SwitchDelegate(
        value: hidden,
        onChanged: (value) {
          ref.read(appSettingProvider.notifier).updateState(
                (state) => state.copyWith(
                  hidden: value,
                ),
              );
        },
      ),
    );
  }
}

class BatteryOptimizationItem extends ConsumerStatefulWidget {
  const BatteryOptimizationItem({super.key});

  @override
  ConsumerState<BatteryOptimizationItem> createState() =>
      _BatteryOptimizationItemState();
}

class _BatteryOptimizationItemState
    extends ConsumerState<BatteryOptimizationItem> with WidgetsBindingObserver {
  bool? _ignoring;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-read once the user returns from the system exemption dialog/settings.
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    final ignoring = await app?.isIgnoringBatteryOptimizations();
    if (mounted) {
      setState(() {
        _ignoring = ignoring;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListItem(
        title: Text(appLocalizations.batteryOptimization),
        subtitle: Text((_ignoring ?? false)
            ? appLocalizations.batteryExempt
            : appLocalizations.batteryOptimizationDesc),
        trailing: switch (_ignoring) {
          true => Icon(Icons.check_circle, color: context.colorScheme.primary),
          false => const Icon(Icons.arrow_forward_ios, size: 16),
          null => const SizedBox.square(dimension: 24),
        },
        onTap: (_ignoring ?? true)
            ? null
            : () async {
                await app?.requestIgnoreBatteryOptimizations();
                await _refresh();
              },
      );
}

class AutoStartItem extends ConsumerWidget {
  const AutoStartItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListItem(
        title: Text(appLocalizations.autoStart),
        subtitle: Text(appLocalizations.autoStartDesc),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          unawaited(app?.openAutoStartSettings());
        },
      );
}

class MotionModeItem extends ConsumerWidget {
  const MotionModeItem({super.key});

  String _label(AppMotionMode mode) => switch (mode) {
        AppMotionMode.automatic => appLocalizations.motionAutomatic,
        AppMotionMode.full => appLocalizations.motionFull,
        AppMotionMode.reduced => appLocalizations.motionReduced,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(appSettingProvider.select((s) => s.motionMode));
    return ListItem(
      title: Text(appLocalizations.motionTitle),
      subtitle: Text(_label(mode)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final selected = await showDialog<AppMotionMode>(
          context: context,
          builder: (_) => OptionsDialog<AppMotionMode>(
            title: appLocalizations.motionTitle,
            options: AppMotionMode.values,
            value: mode,
            textBuilder: _label,
            subtitleBuilder: (option) => switch (option) {
              AppMotionMode.automatic =>
                Text(appLocalizations.motionAutomaticDesc),
              AppMotionMode.full => null,
              AppMotionMode.reduced => Text(appLocalizations.reduceMotionDesc),
            },
          ),
        );
        if (selected == null || !context.mounted) return;
        ref.read(appSettingProvider.notifier).updateState(
              (state) => state.copyWith(motionMode: selected),
            );
      },
    );
  }
}

class OpenLogsItem extends ConsumerWidget {
  const OpenLogsItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final openLogs = ref.watch(
      effectiveAppSettingProvider.select((state) => state.openLogs),
    );
    final isEnabled =
        !ref.watch(settingManagedProvider(SubscriptionSetting.openLogs));
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: ListItem.switchItem(
        title: Text(appLocalizations.logcat),
        subtitle: Text(appLocalizations.logcatDesc),
        delegate: SwitchDelegate(
          value: openLogs,
          onChanged: isEnabled
              ? (bool value) {
                  ref.read(appSettingProvider.notifier).updateState(
                        (state) => state.copyWith(
                          openLogs: value,
                        ),
                      );
                }
              : null,
        ),
      ),
    );
  }
}

class AutoCheckUpdateItem extends ConsumerWidget {
  const AutoCheckUpdateItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final autoCheckUpdate = ref.watch(
      effectiveAppSettingProvider.select((state) => state.autoCheckUpdate),
    );
    final isEnabled =
        !ref.watch(settingManagedProvider(SubscriptionSetting.autoCheckUpdate));
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: ListItem.switchItem(
        title: Text(appLocalizations.autoCheckUpdate),
        subtitle: Text(appLocalizations.autoCheckUpdateDesc),
        delegate: SwitchDelegate(
          value: autoCheckUpdate,
          onChanged: isEnabled
              ? (bool value) {
                  ref.read(appSettingProvider.notifier).updateState(
                        (state) => state.copyWith(
                          autoCheckUpdate: value,
                        ),
                      );
                }
              : null,
        ),
      ),
    );
  }
}

class ZashboardInAppItem extends ConsumerWidget {
  const ZashboardInAppItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zashboardInApp = ref.watch(
      appSettingProvider.select((state) => state.zashboardInApp),
    );
    return ListItem.switchItem(
      title: Text(appLocalizations.zashboardInApp),
      subtitle: Text(appLocalizations.zashboardInAppDesc),
      delegate: SwitchDelegate(
        value: zashboardInApp,
        onChanged: (bool value) {
          ref.read(appSettingProvider.notifier).updateState(
                (state) => state.copyWith(
                  zashboardInApp: value,
                ),
              );
        },
      ),
    );
  }
}

class ApplicationSettingView extends ConsumerWidget {
  const ApplicationSettingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsList(children: [
        if (ref.watch(managedSettingsProvider).isNotEmpty)
          const OverrideProviderSettingsItem(),
        SettingsSection(
            title: appLocalizations.app,
            child: SettingsGroup(children: [
              const MinimizeItem(),
              if (system.isDesktop) ...[
                const AutoLaunchItem(),
                const SilentLaunchItem(),
              ],
              const AutoRunItem(),
              const CloseConnectionsItem(),
              const AutoCheckUpdateItem(),
              const MotionModeItem(),
              if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)
                const ZashboardInAppItem(),
            ])),
        if (Platform.isAndroid)
          SettingsSection(
              title: appLocalizations.system,
              child: const SettingsGroup(children: [
                HiddenItem(),
                BatteryOptimizationItem(),
                AutoStartItem(),
                CrashlyticsItem(),
              ])),
        SettingsSection(
            title: appLocalizations.logs,
            child: SettingsGroup(children: [
              const OpenLogsItem(),
              if (system.isDesktop) const OpenLogsFolderItem(),
            ])),
        const SettingsGroup(children: [ResetAppItem()]),
      ]);
}
