import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/profile_candidate.dart';
import 'package:gektusclashx/common/yaml_dump.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/notify/views.dart';
import 'package:gektusclashx/pages/editor.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/about.dart';
import 'package:gektusclashx/views/access.dart';
import 'package:gektusclashx/views/application_setting.dart';
import 'package:gektusclashx/views/config/config.dart';
import 'package:gektusclashx/views/hotkey.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' show dirname, join;
import 'package:re_editor/re_editor.dart';
import 'package:re_highlight/languages/yaml.dart';
import 'package:re_highlight/styles/atom-one-dark.dart';
import 'package:re_highlight/styles/atom-one-light.dart';

import 'backup_and_recovery.dart';
import 'developer.dart';
import 'theme.dart';

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolboxViewState();
}

class _ToolboxViewState extends ConsumerState<ToolsView> {
  final _firstTVFocusNode = FocusNode(debugLabel: 'TV settings first item');

  @override
  void dispose() {
    _firstTVFocusNode.dispose();
    super.dispose();
  }

  ListItem<dynamic> _buildNavigationMenuItem(NavigationItem navigationItem) {
    final title = Intl.message(navigationItem.label.name);
    final leading = _SettingsLeading(child: navigationItem.icon);
    final subtitle = navigationItem.description == null
        ? null
        : Text(Intl.message(navigationItem.description!));
    final fullPage = globalState.appState.viewMode != ViewMode.mobile &&
        !(ref.watch(isAndroidTVProvider).valueOrNull ?? false) &&
        const {PageLabel.connections, PageLabel.logs}
            .contains(navigationItem.label);
    if (fullPage) {
      return ListItem(
        leading: leading,
        title: Text(title),
        subtitle: subtitle,
        trailing: const _SettingsChevron(),
        onTap: () => unawaited(BaseNavigator.push<void>(
          context,
          CommonScaffold(
              disableBackground: true, title: title, body: navigationItem.view),
        )),
      );
    }
    return ListItem.open(
      leading: leading,
      title: Text(title),
      subtitle: subtitle,
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: title,
        widget: navigationItem.view,
        maxWidth: navigationItem.label == PageLabel.resources ? 400 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm2 = ref.watch(
      appSettingProvider.select(
        (state) => VM2(a: state.locale, b: state.developerMode),
      ),
    );
    final appLocale = AppLocalizations.of(context);
    final navigationItems = ref.watch(
      moreToolsSelectorStateProvider.select((state) => state.navigationItems),
    );
    final networkNavigationItems = navigationItems
        .where(
          (item) =>
              item.label == PageLabel.connections ||
              item.label == PageLabel.resources,
        )
        .toList();
    final systemNavigationItems = navigationItems
        .where(
          (item) =>
              item.label != PageLabel.connections &&
              item.label != PageLabel.resources,
        )
        .toList();
    final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;

    final content = SettingsList(
      maxWidth: double.infinity,
      children: [
        _SettingsSection(
          title: appLocale.app,
          children: [
            _LocaleItem(focusNode: _firstTVFocusNode),
            const _ThemeItem(),
            if (ref.watch(notifyProvider.select((n) => n.source != null)))
              ListItem.open(
                leading: const _SettingsLeading(
                    child: Icon(Icons.notifications_none_rounded)),
                title: Text(appLocale.notifyCenter),
                trailing: const _SettingsChevron(),
                delegate: OpenDelegate(
                    title: appLocale.notifyCenter,
                    maxWidth: 460,
                    widget: const NotifySettings()),
              ),
            const _SettingItem(),
            if (system.isDesktop) const _HotkeyItem(),
            const _BackupItem(),
            const _InfoItem(),
          ],
        ),
        _SettingsSection(
          title: appLocale.network,
          children: [
            for (final item in networkNavigationItems)
              _buildNavigationMenuItem(item),
            if (Platform.isAndroid) const _AccessItem(),
            if (Platform.isWindows) const _LoopbackItem(),
            const _ConfigItem(),
          ],
        ),
        _SettingsSection(
          title: appLocale.system,
          children: [
            if (ref.watch(currentProfileProvider
                .select((profile) => profile?.showRuntimeConfig ?? false)))
              const _RuntimeConfigItem(),
            for (final item in systemNavigationItems)
              _buildNavigationMenuItem(item),
            const _CoreStatusItem(),
            if (vm2.b) const _DeveloperItem(),
          ],
        ),
      ],
    );
    if (!isAndroidTV) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 4),
          child: Text(
            appLocale.settings,
            style: context.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: TVDrawerEdge(child: content),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsSection extends ConsumerWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final tvRadius = BorderRadius.circular(16);
    return SettingsSection(
      title: title,
      child: ListTileTheme.merge(
        minTileHeight: isTV ? 64 : 72,
        titleAlignment: ListTileTitleAlignment.center,
        child: isTV
            ? Column(spacing: 4, children: [
                for (final child in children)
                  TVFocusEffect(
                    inset: true,
                    enabled: true,
                    scrollAlignment: 0.5,
                    borderRadius: tvRadius,
                    child: Material(
                      color: context.colorScheme.surfaceContainerLow,
                      shape: RoundedSuperellipseBorder(borderRadius: tvRadius),
                      clipBehavior: Clip.antiAlias,
                      child: child,
                    ),
                  ),
              ])
            : SettingsGroup(children: children),
      ),
    );
  }
}

class _SettingsLeading extends StatelessWidget {
  const _SettingsLeading({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconTheme(
          data: IconThemeData(
            size: 24,
            color: context.colorScheme.onSecondaryContainer,
          ),
          child: child,
        ),
      );
}

class _SettingsChevron extends StatelessWidget {
  const _SettingsChevron();

  @override
  Widget build(BuildContext context) => Icon(
        Icons.chevron_right_rounded,
        color: context.colorScheme.onSurfaceVariant,
      );
}

class _LocaleItem extends ConsumerWidget {
  const _LocaleItem({this.focusNode});

  final FocusNode? focusNode;

  String _getLocaleString(BuildContext context, Locale? locale) {
    return switch (locale?.languageCode) {
      null => AppLocalizations.of(context).systemLanguage,
      'en' => 'English',
      'ja' => '日本語',
      'ru' => 'Русский',
      'zh' => '简体中文',
      _ => Intl.message(locale.toString()),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocale = AppLocalizations.of(context);
    final locale =
        ref.watch(appSettingProvider.select((state) => state.locale));
    final currentLocale = utils.getLocaleForString(locale);
    return ListItem<Locale?>.options(
      focusNode: focusNode,
      leading: const _SettingsLeading(
        child: Icon(Icons.language_rounded),
      ),
      title: Text(appLocale.language),
      subtitle: Text(_getLocaleString(context, currentLocale)),
      trailing: Icon(
        Icons.expand_more_rounded,
        color: context.colorScheme.onSurfaceVariant,
      ),
      delegate: OptionsDelegate(
        title: appLocale.language,
        options: [null, ...AppLocalizations.delegate.supportedLocales],
        onChanged: (locale) {
          ref.read(appSettingProvider.notifier).updateState(
                (state) => state.copyWith(locale: locale?.toString()),
              );
        },
        textBuilder: (locale) => _getLocaleString(context, locale),
        value: currentLocale,
      ),
    );
  }
}

class _ThemeItem extends StatelessWidget {
  const _ThemeItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.palette_outlined),
      ),
      title: Text(appLocale.theme),
      subtitle: Text(appLocale.themeDesc),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.theme,
        maxWidth: 460,
        widget: const ThemeView(),
      ),
    );
  }
}

class _BackupItem extends StatelessWidget {
  const _BackupItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.cloud_sync_outlined),
      ),
      title: Text(appLocale.backupAndRecovery),
      subtitle: Text(appLocale.backupAndRecoveryDesc),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.backupAndRecovery,
        widget: const BackupAndRecovery(),
      ),
    );
  }
}

class _HotkeyItem extends StatelessWidget {
  const _HotkeyItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.keyboard_rounded),
      ),
      title: Text(appLocale.hotkeyManagement),
      subtitle: Text(appLocale.hotkeyManagementDesc),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.hotkeyManagement,
        widget: const HotKeyView(),
      ),
    );
  }
}

class _LoopbackItem extends StatelessWidget {
  const _LoopbackItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem(
      leading: const _SettingsLeading(
        child: Icon(Icons.lock_open_rounded),
      ),
      title: Text(appLocale.loopback),
      subtitle: Text(appLocale.loopbackDesc),
      trailing: Icon(
        Icons.open_in_new_rounded,
        color: context.colorScheme.onSurfaceVariant,
      ),
      onTap: () {
        windows?.runas(
          '"${join(dirname(Platform.resolvedExecutable), "EnableLoopback.exe")}"',
          "",
        );
      },
    );
  }
}

class _AccessItem extends StatelessWidget {
  const _AccessItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.apps_rounded),
      ),
      title: Text(appLocale.accessControl),
      subtitle: Text(appLocale.accessControlDesc),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.appAccessControl,
        widget: const AccessView(),
      ),
    );
  }
}

class _ConfigItem extends StatelessWidget {
  const _ConfigItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.tune_rounded),
      ),
      title: Text(appLocale.basicConfig),
      subtitle: Text(appLocale.basicConfigDesc),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.override,
        widget: const ConfigView(),
      ),
    );
  }
}

class _SettingItem extends StatelessWidget {
  const _SettingItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.settings_rounded),
      ),
      title: Text(appLocale.application),
      subtitle: Text(appLocale.applicationDesc),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.application,
        widget: const ApplicationSettingView(),
      ),
    );
  }
}

class _RuntimeConfigItem extends ConsumerWidget {
  const _RuntimeConfigItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocale = AppLocalizations.of(context);
    return ListItem(
      leading: const _SettingsLeading(
        child: Icon(Icons.code_rounded),
      ),
      title: Text(appLocale.runtimeConfig),
      trailing: const _SettingsChevron(),
      onTap: () {
        final config = ref.read(visibleRuntimeConfigProvider);
        if (config == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(appLocale.runtimeConfigNotAvailable)),
          );
          return;
        }

        unawaited(
            BaseNavigator.push<void>(context, const _RuntimeConfigPage()));
      },
    );
  }
}

class _RuntimeConfigPage extends ConsumerWidget {
  const _RuntimeConfigPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(visibleRuntimeConfigProvider);
    if (config == null) {
      return CommonScaffold(
        disableBackground: true,
        title: appLocalizations.runtimeConfig,
        body: Center(child: Text(appLocalizations.runtimeConfigNotAvailable)),
      );
    }
    return _RuntimeConfigViewer(key: ObjectKey(config), config: config);
  }
}

class _RuntimeConfigViewer extends ConsumerStatefulWidget {
  const _RuntimeConfigViewer({super.key, required this.config});
  final Map<String, dynamic> config;

  @override
  ConsumerState<_RuntimeConfigViewer> createState() =>
      _RuntimeConfigViewerState();
}

class _RuntimeConfigViewerState extends ConsumerState<_RuntimeConfigViewer> {
  late final CodeLineEditingController _controller;
  late final CodeFindController _findController;

  @override
  void initState() {
    super.initState();
    final buffer = StringBuffer();
    yamlDump(buffer, widget.config, 0);
    _controller = CodeLineEditingController.fromText(buffer.toString());
    _findController = CodeFindController(_controller);
  }

  @override
  void dispose() {
    _findController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobileView = ref.watch(isMobileViewProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CommonScaffold(
      disableBackground: true,
      title: AppLocalizations.of(context).runtimeConfig,
      actions: [
        IconButton(
          tooltip: appLocalizations.search,
          onPressed: _findController.findMode,
          icon: const Icon(Icons.search),
        ),
      ],
      body: CodeEditor(
        readOnly: true,
        controller: _controller,
        findController: _findController,
        findBuilder: (context, controller, readOnly) => FindPanel(
          controller: controller,
          readOnly: readOnly,
          isMobileView: isMobileView,
        ),
        padding: const EdgeInsets.only(right: 16),
        scrollbarBuilder: (context, child, details) => CommonScrollBar(
          controller: details.controller,
          child: child,
        ),
        toolbarController: ContextMenuControllerImpl(editable: false),
        indicatorBuilder: (
          context,
          editingController,
          chunkController,
          notifier,
        ) =>
            Row(
          children: [
            DefaultCodeLineNumber(
              controller: editingController,
              notifier: notifier,
            ),
            const SizedBox(width: 16),
          ],
        ),
        style: CodeEditorStyle(
          fontSize: MediaQuery.textScalerOf(context).scale(
            context.textTheme.bodyLarge?.fontSize ?? 16,
          ),
          fontFamily: FontFamily.jetBrainsMono.value,
          codeTheme: CodeHighlightTheme(
            languages: {'yaml': CodeHighlightThemeMode(mode: langYaml)},
            theme: isDark ? atomOneDarkTheme : atomOneLightTheme,
          ),
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.info_outline_rounded),
      ),
      title: Text(appLocale.about),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.about,
        widget: const AboutView(),
      ),
    );
  }
}

class _DeveloperItem extends StatelessWidget {
  const _DeveloperItem();

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem.open(
      leading: const _SettingsLeading(
        child: Icon(Icons.developer_mode_rounded),
      ),
      title: Text(appLocale.developerMode),
      trailing: const _SettingsChevron(),
      delegate: OpenDelegate(
        title: appLocale.developerMode,
        widget: const DeveloperView(),
      ),
    );
  }
}

enum _CoreState { running, restarting, stopped }

class _CoreStatusItem extends StatefulWidget {
  const _CoreStatusItem();

  @override
  State<_CoreStatusItem> createState() => _CoreStatusItemState();
}

class _CoreStatusItemState extends State<_CoreStatusItem> {
  _CoreState _state = _CoreState.stopped;

  @override
  void initState() {
    super.initState();
    unawaited(_checkCoreStatus());
  }

  Future<void> _checkCoreStatus() async {
    try {
      final alive = await clashCore.isInit;
      if (mounted) {
        setState(
            () => _state = alive ? _CoreState.running : _CoreState.stopped);
      }
    } catch (_) {
      if (mounted) setState(() => _state = _CoreState.stopped);
    }
  }

  Color _statusColor(ColorScheme colors) => switch (_state) {
        _CoreState.running => colors.primary,
        _CoreState.restarting => colors.tertiary,
        _CoreState.stopped => colors.error,
      };

  String _statusText(AppLocalizations l) => switch (_state) {
        _CoreState.running => l.coreStatusRunning,
        _CoreState.restarting => l.coreStatusRestarting,
        _CoreState.stopped => l.coreStatusStopped,
      };

  Future<void> _restart() async {
    if (_state == _CoreState.restarting) return;
    setState(() => _state = _CoreState.restarting);
    try {
      await globalState.appController.restartCore();
      if (mounted) setState(() => _state = _CoreState.running);
    } on ProfileResourceException catch (error) {
      // A rejected profile does not shut down the Android service.
      await _checkCoreStatus();
      if (mounted) {
        globalState
            .showNotifier(globalState.appController.profileErrorMessage(error));
      }
    } catch (_) {
      if (mounted) setState(() => _state = _CoreState.stopped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appLocale = AppLocalizations.of(context);
    return ListItem(
      leading: const _SettingsLeading(
        child: Icon(Icons.memory_rounded),
      ),
      title: Text(appLocale.restartCore),
      subtitle: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _statusColor(context.colorScheme),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(child: Text(_statusText(appLocale))),
        ],
      ),
      trailing: Icon(
        Icons.refresh_rounded,
        color: context.colorScheme.onSurfaceVariant,
      ),
      onTap: _restart,
    );
  }
}
