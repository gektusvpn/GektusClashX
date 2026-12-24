import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/manager/hotkey_manager.dart';
import 'package:gektusclashx/manager/manager.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/notify/views.dart';
import 'package:gektusclashx/plugins/app.dart';
import 'package:gektusclashx/plugins/subscriptions.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';

import 'common/app_update_reminder.dart';
import 'common/startup_diagnostics.dart';
import 'controller.dart';
import 'enum/enum.dart';
import 'pages/pages.dart';
import 'widgets/app_update_prompt.dart';
import 'widgets/battery_prompt.dart';
import 'widgets/progress_theme.dart';
import 'widgets/windows_startup_gate.dart';

class MacOSPopoverLayout extends StatelessWidget {
  const MacOSPopoverLayout({super.key, required this.child});

  final Widget child;
  static const contentSize = Size(500, 800);

  @override
  Widget build(BuildContext context) => FittedBox(
        alignment: Alignment.topCenter,
        child: SizedBox.fromSize(size: contentSize, child: child),
      );
}

class Application extends ConsumerStatefulWidget {
  const Application({
    super.key,
  });

  @override
  ConsumerState<Application> createState() => ApplicationState();
}

class ApplicationState extends ConsumerState<Application> {
  Timer? _autoUpdateProfilesTaskTimer;
  final _updateReminder = AppUpdateReminder();

  ColorScheme _getAppColorScheme({
    required Brightness brightness,
    int? primaryColor,
  }) =>
      ref.read(genColorSchemeProvider(brightness));

  ThemeData _getTheme({
    required Brightness brightness,
    required bool isAndroidTV,
    int? primaryColor,
  }) {
    final generatedColorScheme = _getAppColorScheme(
      brightness: brightness,
      primaryColor: primaryColor,
    );
    final colorScheme = brightness == Brightness.dark
        ? generatedColorScheme.toPureBlack(
            ref.read(effectiveThemeProvider).pureBlack,
          )
        : generatedColorScheme;
    final base = ThemeData(
      useMaterial3: true,
      progressIndicatorTheme: materialProgressTheme,
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: colorScheme.surfaceContainerLow,
          modalBackgroundColor: colorScheme.surfaceContainerLow),
      pageTransitionsTheme: appPageTransitionsTheme,
      colorScheme: colorScheme,
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
    if (!isAndroidTV) return base;

    Color? focusOverlay(Set<WidgetState> states) =>
        states.contains(WidgetState.focused)
            ? colorScheme.primary.withValues(alpha: 0.16)
            : null;

    BorderSide? focusBorder(Set<WidgetState> states) =>
        states.contains(WidgetState.focused)
            ? BorderSide(color: colorScheme.primary, width: 2)
            : null;

    return base.copyWith(
      focusColor: colorScheme.primary.withValues(alpha: 0.18),
      hoverColor: colorScheme.primary.withValues(alpha: 0.16),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          overlayColor: WidgetStateProperty.resolveWith(focusOverlay),
          side: WidgetStateProperty.resolveWith(focusBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          overlayColor: WidgetStateProperty.resolveWith(focusOverlay),
          side: WidgetStateProperty.resolveWith(focusBorder),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          overlayColor: WidgetStateProperty.resolveWith(focusOverlay),
          side: WidgetStateProperty.resolveWith(focusBorder),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          overlayColor: WidgetStateProperty.resolveWith(focusOverlay),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        focusColor: colorScheme.primaryContainer,
        hoverColor: colorScheme.primaryContainer,
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    if (Platform.isWindows) {
      windows?.enableDarkModeForApp();
    }

    if (Platform.isAndroid) {
      // Pin the highest refresh rate (per session) so the Flutter engine samples
      // 120 Hz at surface creation. A hand-rolled preferredDisplayModeId left LTPO
      // Pixel panels showing 120 Hz while the engine rendered at 60 (visible jank);
      // flutter_displaymode handles the OEM quirks. Best-effort, never fatal.
      unawaited(FlutterDisplayMode.setHighRefreshRate().catchError((_) {}));
    }

    globalState.startGroupsUpdateTask();
    _autoUpdateProfilesTask();
    globalState.appController = AppController(context, ref);
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      startupLog('first Dart post-frame');
      final currentContext = globalState.navigatorKey.currentContext;
      if (currentContext != null) {
        globalState.appController = AppController(currentContext, ref);
      }
      try {
        await globalState.appController.init();
        if (mounted) {
          if (Platform.isAndroid) attachSubscriptionSchedule(ref);
          attachNotifications(ref, (target) async {
            if (Platform.isLinux || Platform.isWindows) {
              await window?.show(source: 'notification');
            }
            final context =
                globalState.navigatorKey.currentState?.overlay?.context;
            if (context != null && context.mounted) {
              unawaited(showNotifications(context, target: target));
            }
          });
        }
        if (Platform.isWindows) windowsStartupReady.value = true;
      } catch (error, stack) {
        if (!Platform.isWindows) rethrow;
        startupLog('controller startup failed: $error\n$stack');
        windowsStartupError.value =
            'Startup failed. Exit and reopen GektusClashX; see the startup log.';
        return;
      }
      globalState.appController.initLink();
      app?.initShortcuts();
    });
  }

  void _autoUpdateProfilesTask() {
    _autoUpdateProfilesTaskTimer = Timer(const Duration(minutes: 20), () async {
      try {
        if (ref.read(initProvider)) {
          await globalState.appController.autoUpdateProfiles();
        }
      } finally {
        if (mounted) _autoUpdateProfilesTask();
      }
    });
  }

  Widget _buildPlatformState(Widget child) {
    if (system.isDesktop) {
      return WindowManager(
        child: TrayManager(
          child: HotKeyManager(
            child: ProxyManager(
              child: child,
            ),
          ),
        ),
      );
    }
    return AndroidManager(
      child: TileManager(
        child: child,
      ),
    );
  }

  Widget _buildState(Widget child) => AppStateManager(
        child: ClashManager(
          child: ConnectivityManager(
            onConnectivityChanged: (results) async {
              if (!results.contains(ConnectivityResult.vpn) &&
                  !await clashCore.closeConnections()) {
                commonPrint.log(
                    'Could not confirm connection cleanup after network change');
              }
              globalState.appController.updateLocalIp();
              globalState.appController.addCheckIpNumDebounce();
            },
            child: child,
          ),
        ),
      );

  Widget _buildPlatformApp(Widget child) {
    if (system.isDesktop) {
      return WindowHeaderContainer(
        child: Platform.isWindows ? WindowsStartupGate(child: child) : child,
      );
    }
    return VpnManager(
      child: child,
    );
  }

  Widget _buildApp(Widget child) => MessageManager(
        child: ThemeManager(
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) => _buildPlatformState(
        _buildState(
          Consumer(
            builder: (_, ref, child) {
              final locale =
                  ref.watch(appSettingProvider.select((state) => state.locale));
              final themeProps = ref.watch(effectiveThemeProvider);
              final isAndroidTV =
                  ref.watch(isAndroidTVProvider).valueOrNull ?? false;
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                navigatorKey: globalState.navigatorKey,
                checkerboardRasterCacheImages: false,
                checkerboardOffscreenLayers: false,
                showPerformanceOverlay: false,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate
                ],
                builder: (_, child) {
                  final Widget app = AppEnvManager(
                    child: _buildPlatformApp(
                      _buildApp(child!),
                    ),
                  );

                  return Platform.isMacOS
                      ? MacOSPopoverLayout(child: app)
                      : app;
                },
                scrollBehavior: BaseScrollBehavior(),
                title: appName,
                locale: utils.getLocaleForString(locale),
                supportedLocales: AppLocalizations.delegate.supportedLocales,
                themeMode: themeProps.themeMode,
                theme: _getTheme(
                  brightness: Brightness.light,
                  isAndroidTV: isAndroidTV,
                  primaryColor: themeProps.primaryColor,
                ),
                darkTheme: _getTheme(
                  brightness: Brightness.dark,
                  isAndroidTV: isAndroidTV,
                  primaryColor: themeProps.primaryColor,
                ),
                home: child,
              );
            },
            child: Consumer(
              builder: (_, ref, child) => AppUpdatePromptHost(
                updates: ref.watch(initProvider)
                    ? globalState.appController.appUpdateState
                    : null,
                reminder: _updateReminder,
                isAndroid: Platform.isAndroid,
                isTV: ref.watch(isAndroidTVProvider).valueOrNull ?? false,
                onUpdate: () async {
                  final controller = globalState.appController
                    ..toPage(PageLabel.dashboard);
                  if (Platform.isAndroid) {
                    await controller.downloadAndroidAppUpdate();
                  } else {
                    await controller.openAppUpdateDownload();
                  }
                },
                child: BatteryPromptHost(
                  connected: Platform.isAndroid &&
                      ref.watch(isAndroidTVProvider).valueOrNull == false &&
                      ref.watch(initProvider) &&
                      ref.watch(runTimeProvider.select((time) => time != null)),
                  isExempt: () async =>
                      await app?.isIgnoringBatteryOptimizations() ?? true,
                  request: () async {
                    await app?.requestIgnoreBatteryOptimizations();
                  },
                  child: child!,
                ),
              ),
              child: const HomePage(),
            ),
          ),
        ),
      );

  @override
  void dispose() {
    linkManager.destroy();
    globalState.stopGroupsUpdateTask();
    _autoUpdateProfilesTaskTimer?.cancel();
    globalState.appController.stopSubscriptionRetries();
    if (Platform.isAndroid) subscriptionChannel.setMethodCallHandler(null);
    if (Platform.isAndroid) {
      // Activity teardown (recreation, "don't keep activities", OEM kill) must
      // not shut the core down: the FGS/tunnel outlives the UI by design, and
      // handleExit()/destroy() here killed the executor under a live VPN.
      // savePreferences() is debounced/saved-on-pause, so fire-and-forget it to
      // honor the synchronous State.dispose() contract.
      unawaited(globalState.appController.savePreferences());
      super.dispose();
      return;
    }
    // Desktop teardown ends in system.exit(); run it detached so dispose() stays
    // synchronous (no await before super.dispose()).
    unawaited(_desktopTeardown());
    super.dispose();
  }

  Future<void> _desktopTeardown() async {
    await clashCore.destroy();
    await globalState.appController.savePreferences();
    await globalState.appController.handleExit();
  }
}
