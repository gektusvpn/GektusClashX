import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/macos_updater.dart';
import 'package:gektusclashx/controller.dart' show CoreRestartReason;
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class AboutView extends StatefulWidget {
  const AboutView({super.key});

  @override
  State<AboutView> createState() => _AboutViewState();
}

class _AboutViewState extends State<AboutView> {
  // A separately updated core can differ from the one bundled with the app.
  late final _coreVersion = clashCore.getCoreVersion().then((version) =>
      version.isNotEmpty ? version : globalState.coreVersion ?? '');
  late final _coreRelease = _checkCoreUpdate();

  Future<Map<String, dynamic>?> _checkCoreUpdate() async {
    if (!system.isDesktop) return null;
    final version = await _coreVersion;
    if (version.isEmpty || !mounted) return null;
    try {
      return await request.checkForCoreUpdate(version);
    } catch (_) {
      // The optional row only appears after a successful update lookup.
      return null;
    }
  }

  Widget _buildUpdatesSection() => SettingsSection(
        title: appLocalizations.aboutUpdates,
        child: FutureBuilder<Map<String, dynamic>?>(
          future: _coreRelease,
          builder: (context, snapshot) => SettingsGroup(children: [
            const UpdateChannelItem(),
            const CheckAppUpdateItem(),
            if (snapshot.data case final release?) _CoreUpdateItem(release),
          ]),
        ),
      );

  Widget _buildLinksSection() {
    Widget link(String title, String url) => ListItem(
          title: Text(title),
          onTap: () => unawaited(globalState.openUrl(url)),
          trailing: const Icon(Icons.open_in_new_rounded),
        );
    return SettingsSection(
      title: appLocalizations.aboutLinks,
      child: SettingsGroup(children: [
        link(appLocalizations.project, 'https://github.com/$repository'),
        link(appLocalizations.originalRepository,
            'https://github.com/chen08209/FlClash'),
        link(appLocalizations.core, 'https://github.com/MetaCubeX/mihomo'),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final version = globalState.appVersionTag.isEmpty
        ? globalState.packageInfo.version
        : globalState.appVersionTag;
    final secondaryStyle = context.textTheme.bodyMedium?.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    return SettingsList(children: [
      SettingsGroup(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _EasterEggDetector(
                child: LayoutBuilder(builder: (context, constraints) {
                  final stacked = constraints.maxWidth <
                      80 + 9 * MediaQuery.textScalerOf(context).scale(22);
                  final icon = Image.asset('assets/images/icon.png',
                      width: 56, height: 56, excludeFromSemantics: true);
                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                          header: true,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(appName,
                                style: context.textTheme.titleLarge),
                          )),
                      const SizedBox(height: 4),
                      Text(version, style: context.textTheme.labelLarge),
                      FutureBuilder<String>(
                        future: _coreVersion,
                        builder: (context, snapshot) {
                          final core = snapshot.data;
                          if (core == null || core.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Text('${appLocalizations.core} $core',
                              style: secondaryStyle);
                        },
                      ),
                    ],
                  );
                  return stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 12,
                          children: [icon, details])
                      : Row(
                          spacing: 16,
                          children: [icon, Expanded(child: details)]);
                }),
                onEasterEgg: () async {
                  await showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text(
                        'REMNAFAMILY ONE LOVE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Unbounded',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            '❤️',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 48),
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            mouseCursor: WidgetStateMouseCursor.clickable,
                            onTap: () {
                              unawaited(globalState.openUrl('https://docs.rw'));
                            },
                            child: Text(
                              'TRY REMNAWAVE',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: context.colorScheme.primary,
                                fontFamily: 'Unbounded',
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      actionsAlignment: MainAxisAlignment.center,
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(appLocalizations.desc, style: secondaryStyle),
            ],
          ),
        ),
      ]),
      _buildUpdatesSection(),
      _buildLinksSection(),
    ]);
  }
}

class CheckAppUpdateItem extends ConsumerStatefulWidget {
  const CheckAppUpdateItem({super.key});

  @override
  ConsumerState<CheckAppUpdateItem> createState() => _CheckAppUpdateItemState();
}

enum _CheckStatus { idle, checking, noUpdate, failed }

class _CheckAppUpdateItemState extends ConsumerState<CheckAppUpdateItem> {
  _CheckStatus _status = _CheckStatus.idle;

  Future<void> _checkUpdate() async {
    if (_status == _CheckStatus.checking) return;
    setState(() => _status = _CheckStatus.checking);
    final controller = globalState.appController;
    final AppUpdateCheckResult result;
    try {
      if (Platform.isMacOS) {
        await macOSUpdater.checkOrInstall();
        if (mounted) setState(() => _status = _CheckStatus.idle);
        return;
      }
      result = await controller.checkAppUpdate();
    } catch (_) {
      if (mounted) setState(() => _status = _CheckStatus.failed);
      return;
    }
    if (!mounted || result == AppUpdateCheckResult.superseded) return;
    setState(() => _status = result == AppUpdateCheckResult.noUpdate
        ? _CheckStatus.noUpdate
        : _CheckStatus.idle);
    if (result == AppUpdateCheckResult.available &&
        (ModalRoute.isCurrentOf(context) ?? false)) {
      globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
      controller.toPage(PageLabel.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appSettingProvider.select((state) => state.updateChannel),
        (_, __) => setState(() => _status = _CheckStatus.idle));
    const icon = Icon(Icons.update, size: ExpressiveLoadingIndicator.size);
    final checking = _status == _CheckStatus.checking;
    final message = switch (_status) {
      _CheckStatus.noUpdate => appLocalizations.checkUpdateError,
      _CheckStatus.failed => appLocalizations.appUpdateCheckFailed,
      _ => null,
    };
    return ListItem(
      title: Platform.isMacOS
          ? ValueListenableBuilder<AppUpdateState?>(
              valueListenable: macOSUpdater.updates,
              builder: (_, update, __) => Text(update != null
                  ? appLocalizations.install
                  : appLocalizations.checkUpdate),
            )
          : Text(appLocalizations.checkUpdate),
      subtitle: message == null
          ? null
          : Semantics(
              liveRegion: true,
              child: Text(message,
                  style: _status == _CheckStatus.failed
                      ? context.textTheme.bodyMedium
                          ?.copyWith(color: context.colorScheme.error)
                      : null),
            ),
      onTap: checking ? null : _checkUpdate,
      trailing: checking
          ? ExpressiveLoadingIndicator(
              color: context.colorScheme.onSurface,
              semanticsLabel: appLocalizations.checking,
              placeholder: icon,
            )
          : icon,
    );
  }
}

class UpdateChannelItem extends ConsumerWidget {
  const UpdateChannelItem({super.key});

  String _label(AppUpdateChannel channel) => switch (channel) {
        AppUpdateChannel.stable => appLocalizations.updateChannelStable,
        AppUpdateChannel.testing => appLocalizations.updateChannelTesting,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channel = ref.watch(
      appSettingProvider.select((state) => state.updateChannel),
    );
    return ListItem(
      title: Text(appLocalizations.updateChannel),
      subtitle: Text(_label(channel)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final selected = await showDialog<AppUpdateChannel>(
          context: context,
          builder: (_) => OptionsDialog<AppUpdateChannel>(
            title: appLocalizations.updateChannel,
            options: AppUpdateChannel.values,
            value: channel,
            textBuilder: _label,
            subtitleBuilder: (option) => Text(option == AppUpdateChannel.stable
                ? appLocalizations.updateChannelStableDescription
                : appLocalizations.updateChannelDescription),
          ),
        );
        if (selected == null || !context.mounted) return;
        ref.read(appSettingProvider.notifier).updateState(
              (state) => state.copyWith(updateChannel: selected),
            );
      },
    );
  }
}

class _CoreUpdateItem extends StatefulWidget {
  const _CoreUpdateItem(this.release);

  final Map<String, dynamic> release;

  @override
  State<_CoreUpdateItem> createState() => _CoreUpdateItemState();
}

class _CoreUpdateItemState extends State<_CoreUpdateItem> {
  bool _busy = false;
  bool _downloading = false;
  double? _progress;
  String _error = '';

  String get _coreAssetName {
    final arch = Platform.version.contains('arm64') ||
            Platform.version.contains('aarch64')
        ? 'arm64'
        : 'amd64';
    final platform = Platform.isWindows
        ? 'windows'
        : Platform.isMacOS
            ? 'macos'
            : 'linux';
    final ext = Platform.isWindows ? '.exe' : '';
    return 'GektusClashCore-$platform-$arch$ext';
  }

  Future<void> _download() async {
    if (_busy) return;
    final assets = widget.release['assets'] as List<dynamic>? ?? [];
    final name = _coreAssetName;
    final asset = assets
        .cast<Map<String, dynamic>>()
        .where((a) => (a['name'] as String?) == name)
        .firstOrNull;
    if (asset == null) {
      setState(() => _error = appLocalizations.coreUpdateAssetNotFound);
      return;
    }
    final url = asset['browser_download_url'] as String;
    setState(() {
      _busy = true;
      _downloading = true;
      _progress = null;
      _error = '';
    });
    final error = await request.downloadCoreUpdate(
      url,
      appPath.corePendingPath,
      expectedDigest: asset['digest'] as String?,
      onProgress: (received, total) {
        if (!mounted || total <= 0) return;
        setState(() => _progress = (received / total).clamp(0.0, 1.0));
      },
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _downloading = false;
      if (error != null) {
        _error = switch (error) {
          CoreUpdateDownloadError.verificationFailed =>
            appLocalizations.appUpdateVerificationFailed,
          CoreUpdateDownloadError.downloadFailed =>
            appLocalizations.appUpdateDownloadFailed,
        };
      }
    });
    if (error == null) {
      await _showRestartDialog();
    }
  }

  Future<void> _showRestartDialog() async {
    await globalState.showCommonDialog<void>(
      dismissible: false,
      child: CommonDialog(
        title: appLocalizations.coreUpdateSuccess,
        actions: [
          TextButton(
            onPressed: () {
              // Restart only the core, not the whole app. reStart applies the
              // pending binary (helper swap on Windows) and re-inits in place, so
              // the Dart run-state stays in sync — a full app restart
              // (handleRestart) left the UI thinking the core was stopped while it
              // was actually up and proxying.
              // Close the dialog + the About sheet and jump to the dashboard so the
              // restart happens on the main screen, not buried in settings.
              globalState.navigatorKey.currentState
                  ?.popUntil((route) => route.isFirst);
              globalState.appController.toPage(PageLabel.dashboard);
              unawaited(globalState.appController
                  .restartCore(reason: CoreRestartReason.coreUpdate));
            },
            child: Text(appLocalizations.restart),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final tag =
        (widget.release['tag_name'] as String).replaceFirst('core-', '');
    final subtitle = _error.isNotEmpty
        ? '${appLocalizations.coreUpdateFailed}: $_error'
        : _downloading
            ? appLocalizations.coreUpdateDownloading
            : tag;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListItem(
          title: Text(
            appLocalizations.coreUpdateAvailable,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(subtitle),
          onTap: _busy ? null : _download,
          trailing: Icon(Icons.system_update, color: color),
        ),
        if (_downloading)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LinearProgressIndicator(
              value: _progress,
              semanticsLabel: appLocalizations.coreUpdateDownloading,
            ),
          ),
      ],
    );
  }
}

class _EasterEggDetector extends StatefulWidget {
  const _EasterEggDetector({
    required this.child,
    required this.onEasterEgg,
  });
  final Widget child;
  final VoidCallback onEasterEgg;

  @override
  State<_EasterEggDetector> createState() => _EasterEggDetectorState();
}

class _EasterEggDetectorState extends State<_EasterEggDetector> {
  int _counter = 0;
  Timer? _timer;

  void _handleTap() {
    _counter++;
    if (_counter >= 10) {
      widget.onEasterEgg();
      _resetCounter();
    } else {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 1), _resetCounter);
    }
  }

  void _resetCounter() {
    _counter = 0;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        excludeFromSemantics: true,
        onTap: _handleTap,
        child: widget.child,
      );
}
