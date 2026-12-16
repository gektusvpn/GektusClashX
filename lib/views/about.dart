import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  List<Widget> _buildUpdatesSection(BuildContext context) => generateSection(
        separated: false,
        title: appLocalizations.aboutUpdates,
        items: [
          const UpdateChannelItem(),
          const CheckAppUpdateItem(),
          if (system.isDesktop) const _CoreUpdateItem(),
        ],
      );

  List<Widget> _buildLinksSection(BuildContext context) => generateSection(
        separated: false,
        title: appLocalizations.aboutLinks,
        items: [
          ListItem(
            title: Text(appLocalizations.project),
            onTap: () {
              globalState.openUrl(
                "https://github.com/$repository",
              );
            },
            trailing: const Icon(Icons.open_in_new_rounded),
          ),
          ListItem(
            title: Text(appLocalizations.originalRepository),
            onTap: () {
              globalState.openUrl(
                "https://github.com/chen08209/FlClash",
              );
            },
            trailing: const Icon(Icons.open_in_new_rounded),
          ),
          ListItem(
            title: Text(appLocalizations.core),
            onTap: () {
              globalState.openUrl(
                "https://github.com/MetaCubeX/mihomo",
              );
            },
            trailing: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final items = [
      ListTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EasterEggDetector(
              child: Wrap(
                spacing: 16,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Image.asset(
                      'assets/images/icon.png',
                      width: 64,
                      height: 64,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appName,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        globalState.packageInfo.version,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 4),
                      const _CoreVersionWidget(),
                    ],
                  )
                ],
              ),
              onEasterEgg: () {
                showDialog(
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
                          onTap: () {
                            globalState.openUrl('https://docs.rw');
                          },
                          child: const Text(
                            'TRY REMNAWAVE',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.blue,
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
            const SizedBox(
              height: 24,
            ),
            Text(
              appLocalizations.desc,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      const SizedBox(
        height: 12,
      ),
      ..._buildUpdatesSection(context),
      const SizedBox(height: 12),
      ..._buildLinksSection(context),
    ];
    return Padding(
      padding: kMaterialListPadding.copyWith(
        top: 16,
        bottom: 16,
      ),
      child: generateListView(items),
    );
  }
}

class CheckAppUpdateItem extends StatefulWidget {
  const CheckAppUpdateItem({super.key});

  @override
  State<CheckAppUpdateItem> createState() => _CheckAppUpdateItemState();
}

class _CheckAppUpdateItemState extends State<CheckAppUpdateItem> {
  bool _isChecking = false;

  Future<void> _checkUpdate() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      await globalState.appController.checkAppUpdate(handleError: true);
    } catch (error) {
      if (mounted) context.showSnackBar(error.toString());
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const icon = Icon(Icons.update, size: ExpressiveLoadingIndicator.size);
    return ListItem(
      title: Text(appLocalizations.checkUpdate),
      onTap: _isChecking ? null : _checkUpdate,
      trailing: _isChecking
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
      subtitle: Text(
          '${_label(channel)}. ${appLocalizations.updateChannelDescription}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final selected = await showDialog<AppUpdateChannel>(
          context: context,
          builder: (_) => OptionsDialog<AppUpdateChannel>(
            title: appLocalizations.updateChannel,
            options: AppUpdateChannel.values,
            textBuilder: _label,
            value: channel,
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

class _CoreVersionWidget extends StatelessWidget {
  const _CoreVersionWidget();

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        // Prefer the running instance — after a standalone core update it is
        // the only truthful source; the build-time constant covers a stopped
        // core.
        future: clashCore.getCoreVersion(),
        builder: (context, snapshot) {
          final live = snapshot.data;
          final coreVersion =
              live != null && live.isNotEmpty ? live : globalState.coreVersion;
          if (coreVersion == null || coreVersion.isEmpty) {
            return const SizedBox.shrink();
          }
          return Text(
            'Core: $coreVersion',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          );
        },
      );
}

class _CoreUpdateItem extends StatefulWidget {
  const _CoreUpdateItem();

  @override
  State<_CoreUpdateItem> createState() => _CoreUpdateItemState();
}

class _CoreUpdateItemState extends State<_CoreUpdateItem> {
  Map<String, dynamic>? _release;
  bool _busy = false;
  bool _downloading = false;
  double? _progress;
  String _error = '';
  bool _initialCheckDone = false;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialCheckDone) {
      _initialCheckDone = true;
      _check();
    }
  }

  Future<void> _check() async {
    try {
      final coreVersion = await clashCore.getCoreVersion();
      final currentVersion =
          coreVersion.isNotEmpty ? coreVersion : globalState.coreVersion ?? '';
      if (currentVersion.isEmpty) {
        return;
      }
      final release = await request.checkForCoreUpdate(currentVersion);
      if (mounted && release != null) {
        setState(() => _release = release);
      }
    } catch (_) {
      // The item only appears when an update is found; stay hidden on errors.
    }
  }

  Future<void> _download() async {
    if (_busy || _release == null) {
      return;
    }
    final assets = _release!['assets'] as List<dynamic>? ?? [];
    final name = _coreAssetName;
    final asset = assets
        .cast<Map<String, dynamic>>()
        .where((a) => (a['name'] as String?) == name)
        .firstOrNull;
    if (asset == null) {
      setState(() => _error = '$name not found');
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
      _showRestartDialog();
    }
  }

  void _showRestartDialog() {
    globalState.showCommonDialog(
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
              globalState.appController.restartCore();
            },
            child: Text(appLocalizations.restart),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final release = _release;
    if (release == null) {
      return const SizedBox.shrink();
    }
    final color = Theme.of(context).colorScheme.primary;
    final tag = (release['tag_name'] as String).replaceFirst('core-', '');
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
          onTap: _download,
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
        onTap: _handleTap,
        child: widget.child,
      );
}
