import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart' show CancelToken, DioException, DioExceptionType;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/clash/desktop_start.dart';
import 'package:gektusclashx/common/archive.dart';
import 'package:gektusclashx/common/proxies_style.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/proxy_switch.dart';
import 'package:gektusclashx/plugins/app.dart';
import 'package:gektusclashx/plugins/tile.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/services/subscription_notification_service.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/dialog.dart';
import 'package:gektusclashx/widgets/text.dart';

import 'package:path/path.dart' hide windows;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'common/common.dart';
import 'common/diagnostics.dart';
import 'common/macos_updater.dart';
import 'common/profile_candidate.dart';
import 'common/proxy_latency.dart';
import 'common/proxy_snapshot.dart';
import 'common/proxy_switch_intents.dart';
import 'common/startup_diagnostics.dart';
import 'common/subscription_schedule.dart';
import 'models/models.dart';
import 'plugins/vpn.dart';
import 'views/profiles/add_profile.dart';
import 'views/profiles/override_profile.dart';

const _androidAutoCheckUpdateDefaultKey =
    'androidAutoCheckUpdateDefaultInitializedV2';
const _desktopAutoCheckUpdateDefaultKey =
    'desktopAutoCheckUpdateDefaultInitializedV1';

enum CoreRestartReason {
  manual,
  recovery,
  authorization,
  listenerRetry,
  coreUpdate
}

class _CoreUnavailable implements Exception {}

class _ProfileCompatibilityCheckSuperseded implements Exception {
  const _ProfileCompatibilityCheckSuperseded();
}

class AppController {
  AppController(this.context, WidgetRef ref, {this.beginBackgroundApply})
      : _ref = ref;
  final Future<bool> Function()? beginBackgroundApply;
  bool get _headless => beginBackgroundApply != null;
  final _reportedCoreCompatibility = <String>{};
  int? lastProfileModified;
  final BuildContext context;
  final WidgetRef _ref;
  bool get detailedLogsEnabled =>
      _ref.read(effectiveAppSettingProvider).openLogs;
  final appUpdateState = Platform.isMacOS
      ? macOSUpdater.updates
      : ValueNotifier<AppUpdateState?>(null);
  CancelToken? _androidAppUpdateCancelToken;
  int _appUpdateGeneration = 0;

  void invalidateAppUpdate() {
    if (Platform.isMacOS) return; // Sparkle still owns the staged installation.
    _appUpdateGeneration++;
    _androidAppUpdateCancelToken?.cancel();
    appUpdateState.value = null;
  }

  @visibleForTesting
  Future<Map<String, dynamic>?> fetchAppUpdate(AppUpdateChannel channel) =>
      request.checkForUpdate(channel: channel);

  Future<AppUpdateCheckResult> checkAppUpdate({
    Future<Map<String, dynamic>?> Function(AppUpdateChannel)? load,
  }) async {
    final generation = _appUpdateGeneration;
    final channel = _ref.read(appSettingProvider).updateChannel;
    try {
      final data = await (load ?? fetchAppUpdate)(channel);
      if (generation != _appUpdateGeneration) {
        return AppUpdateCheckResult.superseded;
      }
      if (data == null) {
        if (Platform.isAndroid) {
          await androidAppUpdater.cleanup(includePartial: true);
        }
        return generation == _appUpdateGeneration
            ? AppUpdateCheckResult.noUpdate
            : AppUpdateCheckResult.superseded;
      }
      final downloadUri =
          system.isDesktop ? await desktopAppUpdater.downloadUri(data) : null;
      if (generation != _appUpdateGeneration) {
        return AppUpdateCheckResult.superseded;
      }
      appUpdateState.value =
          AppUpdateState.available(data, downloadUri: downloadUri);
      return AppUpdateCheckResult.available;
    } catch (_) {
      if (generation == _appUpdateGeneration) rethrow;
      return AppUpdateCheckResult.superseded;
    }
  }

  void setupClashConfigDebounce() {
    debouncer.call(FunctionTag.setupClashConfig, () async {
      await setupClashConfig();
    });
  }

  void updateClashConfigDebounce() {
    debouncer.call(FunctionTag.updateClashConfig, () async {
      await updateClashConfig();
    });
  }

  void updateGroupsDebounce() {
    debouncer.call(FunctionTag.updateGroups, updateGroups);
  }

  void addCheckIpNumDebounce() {
    debouncer.call(FunctionTag.addCheckIpNum, () {
      _ref.read(checkIpNumProvider.notifier).add();
    });
  }

  void applyProfileDebounce({
    bool silence = false,
  }) {
    debouncer.call(FunctionTag.applyProfile, (bool silent) async {
      try {
        await applyProfile(silence: silent);
      } catch (error) {
        globalState.showNotifier(error.toString());
      }
    }, args: [silence]);
  }

  void savePreferencesDebounce() {
    debouncer.call(FunctionTag.savePreferences, savePreferences);
  }

  final _proxyIntents = ProxySwitchIntents();
  final _unresolvedProxySwitches =
      <(String, String), ({int intent, Map<String, Object?> request})>{};
  Future<void> _proxySwitchQueue = Future.value();
  int _groupsRefresh = 0;
  bool _proxyRecoveryQueued = false;

  void _recoverProxySwitchesSoon() {
    if (_proxyRecoveryQueued || _unresolvedProxySwitches.isEmpty) return;
    _proxyRecoveryQueued = true;
    unawaited(_queueProxySwitch(() async {
      try {
        await _recoverProxySwitches();
      } finally {
        _proxyRecoveryQueued = false;
      }
    }));
  }

  Future<void> changeProxy(String groupName, String proxyName) async {
    final profile = _ref.read(currentProfileIdProvider);
    if (profile == null) return;
    final key = (profile, groupName);
    final intent = _proxyIntents.begin(profile, groupName);
    _unresolvedProxySwitches.remove(key);
    // Visual feedback only. The applied route and persisted selection still
    // come exclusively from a core receipt, including a return to auto mode.
    _ref.read(pendingProxyProvider(groupName).notifier).state =
        proxyName.isEmpty
            ? _ref.read(getProxyNameProvider(groupName))
            : proxyName;
    try {
      final state = await clashCore.proxySwitch({
        'query': true,
        'profile-id': profile,
        'group-name': groupName,
      });
      if (!_isProxyIntentCurrent(profile, groupName, intent)) return;
      if (state == null || state.status != 'state') {
        globalState
            .showNotifier(state?.error ?? 'Proxy selection is unavailable');
        return;
      }
      await _queueProxySwitch(() => _changeProxy(
            profile: profile,
            group: groupName,
            proxy: proxyName,
            intent: intent,
            revision: state.revision,
          ));
    } finally {
      if (_isProxyIntentCurrent(profile, groupName, intent) &&
          _unresolvedProxySwitches[key]?.intent != intent) {
        _finishProxyIntent(profile, groupName, intent);
      }
    }
  }

  void _finishProxyIntent(String profile, String group, int intent) {
    _proxyIntents.finish(profile, group, intent);
    _ref.read(pendingProxyProvider(group).notifier).state = null;
  }

  Future<void> _queueProxySwitch(Future<void> Function() action) {
    final next = _proxySwitchQueue.then((_) => action());
    _proxySwitchQueue = next.catchError((Object _) {});
    return next;
  }

  bool _isProxyIntentCurrent(String profile, String group, int intent) =>
      _ref.read(currentProfileIdProvider) == profile &&
      _proxyIntents.isCurrent(profile, group, intent);

  /// Initialize foreground notification cache with current profile
  void initForegroundCache() {
    final profile = globalState.config.currentProfile;
    if (profile == null) return;

    vpn?.updateProfileInfo(
      profileName: profile.label ?? profile.id,
      serviceName: profile.serviceName ?? '',
    );
  }

  Future<void> showDesktopStartFailure(ListenerResult result,
      {bool connectOnRetry = true}) async {
    final epoch = _statusEpoch;
    final message = switch (result.status) {
      ListenerStatus.port => appLocalizations.vpnStartPort(result.port!),
      ListenerStatus.tun => appLocalizations.vpnStartTun,
      ListenerStatus.config => appLocalizations.vpnStartConfig,
      _ => appLocalizations.vpnStartUnavailable,
    };
    final retry = await globalState.showMessage(
      title: connectOnRetry
          ? appLocalizations.vpnStartFailed
          : appLocalizations.restartCore,
      message: TextSpan(text: message),
      confirmText: appLocalizations.retry,
    );
    if (retry != true || epoch != _statusEpoch || globalState.isStart) return;
    try {
      if (result.status == ListenerStatus.unavailable) {
        await restartCore(reason: CoreRestartReason.listenerRetry);
      } else if (result.status == ListenerStatus.config) {
        await applyProfile(silence: true);
      }
      if (connectOnRetry && epoch == _statusEpoch) await updateStatus(true);
    } catch (error) {
      commonPrint.log('VPN retry failed: ${error.runtimeType}');
      globalState.showNotifier(message);
    }
  }

  Future<void> restartCore(
          {CoreRestartReason reason = CoreRestartReason.manual}) =>
      _restartCore(reason: reason, restore: () => applyProfile(silence: true));

  Future<void> _restartCore({
    required CoreRestartReason reason,
    required Future<void> Function() restore,
  }) async {
    final timer = Stopwatch()..start();
    final event = 'core restart reason=${reason.name}';
    commonPrint.log('$event begin');
    try {
      final vpn = await _restoreCore(restore);
      commonPrint.log(
          '$event complete vpn=$vpn elapsed=${timer.elapsedMilliseconds}ms');
    } catch (error) {
      commonPrint.log(
          '$event failed error=${diagnosticError(error)} elapsed=${timer.elapsedMilliseconds}ms');
      rethrow;
    }
  }

  Future<String> _restoreCore(Future<void> Function() restore) async {
    ++_groupsRefresh;
    _proxyListReceipt = null;
    if (system.isDesktop) {
      // Operation receipts belong to the child process being replaced.
      _proxyIntents.retainProfile(null);
      _unresolvedProxySwitches.clear();
      _ref.invalidate(pendingProxyProvider);
    }
    try {
      await clashCore.restartDesktopProcess();
      await _attachCore();
      await restore();
      if (Platform.isWindows) windowsStartupError.value = null;
    } catch (_) {
      if (system.isDesktop && _ref.read(runTimeProvider.notifier).isStart) {
        await _updateStatus(false);
      }
      rethrow;
    }
    if (_ref.read(runTimeProvider.notifier).isStart) {
      try {
        final epoch = _statusEpoch;
        final started = await globalState.handleStart(
          isCurrent: () =>
              epoch == _statusEpoch &&
              _ref.read(runTimeProvider.notifier).isStart,
        );
        if (!started && system.isDesktop) await _updateStatus(false);
        return started ? 'restored' : 'unconfirmed';
      } on CoreCompatibilityException catch (error) {
        await _updateStatus(false);
        unawaited(_showCoreCompatibilityNotice(error, background: true));
        return 'incompatible';
      }
    }
    return 'inactive';
  }

  // Serializes VPN toggles. A stop issued while a (possibly ~70s) start is in
  // flight must queue behind it, never interleave — otherwise native start/stop
  // ordering is nondeterministic and the tunnel can survive a "disconnected" UI.
  Future<void> _statusOp = Future.value();
  int _statusEpoch = 0;
  // True only while a start/stop op is actually executing _updateStatus (e.g. a
  // ~70s startVpn awaiting VPN consent). A resume-triggered resync must skip
  // while this is set: the tunnel isn't up yet so getRunTime returns null and
  // would clobber the optimistic startTime, tearing down a live tunnel's UI.
  bool _statusOpInFlight = false;
  Future<void> _configSetup = Future.value();
  String? _selectionHandledBySetup;
  ({String profile, String operation})? _submittedSetup;
  Future<void> _coldStartWrites = Future.value();
  ({
    String? profileId,
    DateTime? updated,
    SetupParams params
  })? _appliedAndroidSetup;
  int _appRoutingCheckGeneration = 0;
  bool _appRoutingWarningPending = false;
  static const _appRoutingNotice = 'vpn-app-routing';

  Future<void> updateStatus(bool isStart, {bool startup = false}) {
    if (Platform.isWindows && !startup && !windowsStartupReady.value) {
      startupLog('VPN toggle ignored while startup is incomplete');
      return Future.value();
    }
    final epoch = ++_statusEpoch;
    final op = _statusOp.then((_) async {
      // Superseded by a newer toggle (rapid double-tap, start-then-stop): make
      // it a no-op instead of driving a full redundant bring-up/tear-down.
      if (epoch != _statusEpoch) return;
      _statusOpInFlight = true;
      final wasRunning = _ref.read(runTimeProvider.notifier).isStart;
      try {
        await _updateStatus(isStart, expectedEpoch: epoch);
      } on CoreCompatibilityException catch (error) {
        await StatusBarManager.updateIcon(isConnected: wasRunning);
        unawaited(_showCoreCompatibilityNotice(error));
      } finally {
        _statusOpInFlight = false;
      }
    });
    // Keep the chain alive if one toggle throws, but still surface the error to
    // this caller.
    _statusOp = op.catchError((_) {});
    return op;
  }

  Future<void> _updateStatus(bool isStart, {int? expectedEpoch}) async {
    if (isStart && !await _verifySelectedCoreCompatibility()) return;
    final freshAndroidStart =
        isStart && Platform.isAndroid && !globalState.isStart;
    if (freshAndroidStart) {
      // The Builder needs the new profile before it creates the interface.
      // This also rebuilds the long-lived core executor on reconnect.
      try {
        clashCore.requestGc();
        await _setupClashConfig();
      } on CoreCompatibilityException {
        rethrow;
      } on _ProfileCompatibilityCheckSuperseded {
        return;
      } catch (error) {
        globalState.showNotifier(error.toString());
        return;
      }
    }
    if (expectedEpoch != null && expectedEpoch != _statusEpoch) return;
    if (!isStart || !system.isDesktop) {
      await StatusBarManager.updateIcon(isConnected: isStart);
    }

    if (isStart) {
      // Drop the previous exit-IP immediately so the panel shows "determining" right
      // away instead of flashing the old IP until the debounced check runs.
      detectionState.markChecking();
      // Initialize foreground notification cache before starting
      initForegroundCache();
      final started = await globalState.handleStart(
        tasks: [updateTraffic],
        isCurrent: () => expectedEpoch == null || expectedEpoch == _statusEpoch,
      );
      if (!started) {
        // Bring-up failed (VPN consent denied / establish failed): undo the
        // optimistic "connected" UI instead of leaving a ticking-but-dead state
        // that never self-heals.
        await StatusBarManager.updateIcon(isConnected: false);
        stopRunTimeTimer();
        _ref.read(runTimeProvider.notifier).value = null;
        addCheckIpNumDebounce();
        return;
      }
      if (system.isDesktop) {
        await StatusBarManager.updateIcon(isConnected: true);
      }
      startRunTimeTimer();
      if (freshAndroidStart) {
        unawaited(_refreshProfileState());
        addCheckIpNumDebounce();
        return;
      }
      if (Platform.isAndroid) {
        // Flutter can also attach to a running, headless VPN during startup.
        unawaited(applyProfile(silence: true));
        return;
      }
      final currentLastModified =
          await _ref.read(currentProfileProvider)?.profileLastModified;
      if (currentLastModified == null || lastProfileModified == null) {
        addCheckIpNumDebounce();
        return;
      }
      if (currentLastModified <= (lastProfileModified ?? 0)) {
        addCheckIpNumDebounce();
        return;
      }
      applyProfileDebounce();
    } else {
      handleVpnRoutingRunState(running: false);
      stopRunTimeTimer();
      await globalState.handleStop();
      clashCore.resetTraffic();
      _ref.read(trafficsProvider.notifier).clear();
      _ref.read(totalTrafficProvider.notifier).value = Traffic();
      _ref.read(runTimeProvider.notifier).value = null;
      addCheckIpNumDebounce();
    }
  }

  Timer? _runTimeTimer;

  void startRunTimeTimer() {
    stopRunTimeTimer();
    updateRunTime();
    _runTimeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      updateRunTime();
    });
  }

  void stopRunTimeTimer() {
    _runTimeTimer?.cancel();
    _runTimeTimer = null;
  }

  void updateRunTime() {
    final startTime = globalState.startTime;
    if (startTime != null) {
      final startTimeStamp = startTime.millisecondsSinceEpoch;
      final nowTimeStamp = DateTime.now().millisecondsSinceEpoch;
      _ref.read(runTimeProvider.notifier).value = nowTimeStamp - startTimeStamp;
    } else {
      _ref.read(runTimeProvider.notifier).value = null;
    }
  }

  Future<void> updateTraffic() async {
    final traffic = await clashCore.getTraffic();
    _ref.read(trafficsProvider.notifier).addTraffic(traffic);
    _ref.read(totalTrafficProvider.notifier).value =
        await clashCore.getTotalTraffic();
  }

  Future<void> addProfile(Profile profile, {bool inSetup = false}) async {
    setProfile(profile);
    _selectProfile(profile.id, inSetup: inSetup);
  }

  // Riverpod notifies the listeners synchronously. Keep the cache reset on
  // every selection, but don't enqueue a second setup for an import or rollback.
  void _selectProfile(String id, {required bool inSetup}) {
    _selectionHandledBySetup = inSetup ? id : null;
    try {
      _ref.read(currentProfileIdProvider.notifier).value = id;
    } finally {
      _selectionHandledBySetup = null;
    }
  }

  void _restoreWorkingProfile(String? rejectedId, {String? previousId}) {
    final previous = _groupsProfileId ?? previousId;
    if (previous != null &&
        previous != rejectedId &&
        _ref.read(currentProfileIdProvider) == rejectedId &&
        _ref.read(profilesProvider).getProfile(previous) != null) {
      _selectProfile(previous, inSetup: previous == _groupsProfileId);
    }
  }

  Future<void> _discardRejectedImport(String id, String? previousId) async {
    _restoreWorkingProfile(id, previousId: previousId);
    await deleteProfile(id);
    // The recovery journal was saved with the draft selected.
    if (!await preferences.saveConfig(globalState.config)) {
      throw SubscriptionStateError(SubscriptionIssue.restoreMetadata);
    }
  }

  Future<void> deleteProfile(String id) async {
    _ref.read(profilesProvider.notifier).deleteProfileById(id);
    clearEffect(id);
    if (globalState.config.currentProfileId == id) {
      final profiles = globalState.config.profiles;
      final currentProfileId = _ref.read(currentProfileIdProvider.notifier);
      if (profiles.isNotEmpty) {
        final updateId = profiles.first.id;
        currentProfileId.value = updateId;
      } else {
        currentProfileId.value = null;
        updateStatus(false);
      }
    }
  }

  Future<void> updateProviders() async {
    _ref.read(providersProvider.notifier).value =
        await clashCore.getExternalProviders();
  }

  Future<void> updateLocalIp() async {
    _ref.read(localIpProvider.notifier).value = null;
    await Future.delayed(commonDuration);
    _ref.read(localIpProvider.notifier).value = await utils.getLocalIpAddress();
  }

  // Only explicit one-time imports write personal defaults. Refreshing a
  // subscription or selecting it later must never replay this operation.
  Future<void> _applyImportDefaults(Profile profile) async {
    final headers = profile.subscriptionHeaders;
    if (headers.apply != SubscriptionApply.once) return;
    final isAndroidTV = await _ref.read(isAndroidTVProvider.future);
    final settings = headers.settings;
    if (settings.isNotEmpty) {
      _ref.read(appSettingProvider.notifier).updateState(settings.applyTo);
    }
    final palette = headers.palette(_ref.read(themeSettingProvider));
    if (palette != null && !profile.usePersonalPalette) updateTheme(palette);
    if (profile.activeLocationsView == null) {
      _applyCustomViewSettings(profile, isAndroidTV: isAndroidTV);
    }
  }

  @protected
  void applyConfirmedProfileHeaders(Profile profile) {
    if (_ref.read(currentProfileIdProvider) == profile.id) {
      _ref.read(confirmedSettingsProfileIdProvider.notifier).state = profile.id;
    }
  }

  String profileErrorMessage(Object err) {
    final strings = appLocalizations;
    return switch (err) {
      ProfileResourceException() => strings.profileResourcesUnavailable,
      DioException(response: final response?) => switch (response.statusCode) {
          404 || 410 => strings.profileImportLinkNotFound,
          401 || 403 => strings.profileImportAccessDenied,
          final int status when status >= 500 =>
            strings.profileImportServerError,
          _ => strings.profileImportInvalidResponse,
        },
      TimeoutException() ||
      SocketException() ||
      DioException(
        type: DioExceptionType.connectionError ||
            DioExceptionType.connectionTimeout ||
            DioExceptionType.sendTimeout ||
            DioExceptionType.receiveTimeout ||
            DioExceptionType.badCertificate
      ) =>
        strings.profileImportNetworkError,
      _ => strings.profileImportInvalidResponse,
    };
  }

  // UI callbacks cannot propagate a failed Future. Batch updates still need
  // updateProfile to throw so they can report each failed subscription.
  Future<void> refreshProfile(Profile profile) async {
    try {
      await updateProfile(profile);
    } catch (error) {
      if (context.mounted) {
        globalState.showNotifier(profileErrorMessage(error));
      }
    }
  }

  Future<void> updateProfile(Profile profile, {bool background = false}) async {
    final notifier = _ref.read(profilesProvider.notifier);
    final original = _ref.read(profilesProvider).getProfile(profile.id);
    if (original == null || original.isUpdating) return;
    _refreshRetries.remove(profile.id)?.cancel();
    notifier.updateProfile(profile.id, (p) => p.copyWith(isUpdating: true));
    try {
      final pending =
          ProfileCandidate(File(await appPath.getProfilePath(profile.id)));
      if (await pending.exists) {
        final staged = await _readProfileCandidate(pending);
        final active = _ref.read(currentProfileIdProvider) == profile.id;
        if (active && staged['operation'] != null) {
          if (_headless && !await beginBackgroundApply!()) return;
          await _setupClashConfig();
          if (!_headless) await _refreshProfileState();
          return;
        }
        // Inactive subscriptions are only published on selection. Repeated
        // foreground events must not re-download a still-fresh candidate.
        if (!active && background && staged['source'] == original.url) {
          final data = staged['profile'];
          if (data is Map<String, dynamic>) {
            final fetched =
                DateTime.tryParse(data['lastUpdateDate']?.toString() ?? '');
            if (fetched != null &&
                fetched
                    .add(original.autoUpdateDuration)
                    .isAfter(DateTime.now())) {
              return;
            }
          }
        }
      }
      final prefs = await SharedPreferences.getInstance();
      final download = await original.download(
        shouldSendHeaders: prefs.getBool('sendDeviceHeaders') ?? true,
      );
      if (_headless && !await beginBackgroundApply!()) return;
      await _queueConfigSetup(() async {
        final live = _ref.read(profilesProvider).getProfile(profile.id);
        if (live == null ||
            live.url != original.url ||
            (background &&
                (!live.realAutoUpdate ||
                    live.lastUpdateDate != original.lastUpdateDate))) {
          return;
        }
        if (await pending.exists) {
          final existing = await _readProfileCandidate(pending);
          if (existing['operation'] != null) {
            throw SubscriptionStateError(
                SubscriptionIssue.awaitingConfirmation);
          }
        }
        await pending.clear();
        var stage = SubscriptionIssue.writeCandidate;
        try {
          await replaceProfileBytes(pending.yaml, download.bytes);
          stage = SubscriptionIssue.parseCandidate;
          // This uses the raw decoder only and cannot apply an inactive profile.
          await globalState.getProfileConfig(profile.id,
              candidatePath: pending.yaml.path);
          stage = SubscriptionIssue.writeJournal;
          await _writeProfileCandidate(pending, {
            'source': original.url,
            'profile': download.profile.toJson(),
          });
        } catch (error) {
          await pending.clear();
          throw SubscriptionStateError(stage, error);
        }
        if (_ref.read(currentProfileIdProvider) == profile.id) {
          await _applyClashConfig();
          if (!_headless) await _refreshProfileState();
        }
      });
    } catch (e) {
      // All entry points, including batch refresh and WorkManager.
      commonPrint.log(
          'Subscription update failed: ${diagnosticError(e)} background=$background');
      if (_headless) rethrow;
      if (e is CoreCompatibilityException) {
        unawaited(_showCoreCompatibilityNotice(e,
            profile: profile, background: background));
        return;
      }
      if (e is SubscriptionDeviceLimitException) {
        await _showHwidLimitNotice(e);
        return;
      }
      rethrow;
    } finally {
      notifier.updateProfile(profile.id, (p) => p.copyWith(isUpdating: false));
    }
  }

  Future<Map<String, dynamic>> _readProfileCandidate(
          ProfileCandidate pending) async =>
      Map<String, dynamic>.from(
          json.decode(await pending.metadata.readAsString()) as Map);

  Future<void> _writeProfileCandidate(
          ProfileCandidate pending, Map<String, dynamic> data) =>
      replaceProfileBytes(pending.metadata, utf8.encode(json.encode(data)));

  void _publishSubscription(Profile subscription) {
    _ref.read(profilesProvider.notifier).updateProfile(
          subscription.id,
          (current) => current.copyWith(
            url: subscription.url,
            label: current.label ?? subscription.label,
            subscriptionInfo: subscription.subscriptionInfo,
            autoUpdateDuration: subscription.autoUpdateDuration,
            providerHeaders: subscription.providerHeaders,
            lastUpdateDate: subscription.lastUpdateDate,
          ),
        );
  }

  Future<void> _restoreSubscription(
      ProfileCandidate pending, Map<String, dynamic> journal) async {
    final original = journal['original'];
    if (original is Map && await pending.restorePrevious()) {
      _publishSubscription(
          Profile.fromJson(Map<String, dynamic>.from(original)));
      if (!await preferences.saveConfig(globalState.config)) {
        throw SubscriptionStateError(SubscriptionIssue.restoreMetadata);
      }
    }
  }

  Future<void> _showCoreCompatibilityNotice(
    CoreCompatibilityException error, {
    Profile? profile,
    bool background = false,
  }) async {
    final selected = profile ?? _ref.read(currentProfileProvider);
    final key =
        '${selected?.id}|${error.minimum}|${error.current}|${error.unknown}';
    commonPrint.log('Core compatibility refusal: ${error.diagnostic}');
    if (background && _reportedCoreCompatibility.contains(key)) return;
    _reportedCoreCompatibility.add(key);
    final supportUrl = (error.supportUrl ??
            coreCompatibilitySupportTarget(selected?.providerHeaders))
        ?.trim();
    await globalState.showCommonDialog<void>(
        child: Builder(
      builder: (dialogContext) => CommonDialog(
        title: error.unknown
            ? appLocalizations.tip
            : appLocalizations.coreCompatibilityTitle,
        child: Text(error.message),
        actions: [
          if (supportUrl != null && supportUrl.isNotEmpty)
            TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  unawaited(globalState.openUrl(supportUrl));
                },
                child: Text(appLocalizations.support)),
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(appLocalizations.confirm)),
        ],
      ),
    ));
  }

  bool _sameCompatibilityProfile(Profile? selected) {
    final current = _ref.read(currentProfileProvider);
    return current?.id == selected?.id &&
        current?.providerHeaders[minCoreVersionHeader] ==
            selected?.providerHeaders[minCoreVersionHeader];
  }

  Future<bool> _verifySelectedCoreCompatibility() {
    final selected = _ref.read(currentProfileProvider);
    return ensureSelectedCoreCompatibility(
      selected?.providerHeaders[minCoreVersionHeader],
      readVersion: clashCore.getCoreVersion,
      supportUrl: coreCompatibilitySupportTarget(selected?.providerHeaders),
      isCurrent: () => _sameCompatibilityProfile(selected),
    );
  }

  void _showHwidNotSupportedNotice() {
    globalState.showMessage(
      title: 'HWID',
      message: TextSpan(text: appLocalizations.hwidNotSupported),
      cancelable: false,
    );
  }

  Future<void> _showHwidLimitNotice(
      SubscriptionDeviceLimitException error) async {
    final supportUrl = error.supportUrl;
    await globalState.showCommonDialog<void>(
      child: Builder(
          builder: (dialogContext) => CommonDialog(
                title: appLocalizations.hwidDeviceLimitTitle,
                actions: [
                  if (supportUrl != null && supportUrl.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        unawaited(globalState.openUrl(supportUrl));
                      },
                      child: Text(appLocalizations.support),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(appLocalizations.confirm),
                  ),
                ],
                child: SelectableText(error.message),
              )),
    );
  }

  void setProfile(Profile profile) {
    _ref.read(profilesProvider.notifier).setProfile(profile);
  }

  void setProfileAndAutoApply(Profile profile) {
    _ref.read(profilesProvider.notifier).setProfile(profile);
    if (profile.id == _ref.read(currentProfileIdProvider)) {
      applyProfileDebounce(silence: true);
    }
  }

  void setProfiles(List<Profile> profiles) {
    _ref.read(profilesProvider.notifier).value = profiles;
  }

  void addLog(Log log) {
    _ref.read(logsProvider).add(log);
  }

  void updateOrAddHotKeyAction(HotKeyAction hotKeyAction) {
    final hotKeyActions = _ref.read(hotKeyActionsProvider);
    final index =
        hotKeyActions.indexWhere((item) => item.action == hotKeyAction.action);
    if (index == -1) {
      _ref.read(hotKeyActionsProvider.notifier).value = List.from(hotKeyActions)
        ..add(hotKeyAction);
    } else {
      _ref.read(hotKeyActionsProvider.notifier).value = List.from(hotKeyActions)
        ..[index] = hotKeyAction;
    }
  }

  List<Group> getCurrentGroups() =>
      _ref.read(currentGroupsStateProvider.select((state) => state.value));

  String getRealTestUrl(String? url) => _ref.read(getRealTestUrlProvider(url));

  dynamic addSortNum() => _ref.read(sortNumProvider.notifier).add();

  String? getCurrentGroupName() {
    final currentGroupName = _ref.read(currentProfileProvider.select(
      (state) => state?.currentGroupName,
    ));
    return currentGroupName;
  }

  Future<void> checkLatencies(Iterable<LatencyRequest> requests) {
    final profile = _ref.read(currentProfileIdProvider);
    return checkProxyLatencies(
      requests: requests,
      groups: () => _ref.read(groupsProvider),
      selected: () => _ref.read(selectedMapProvider),
      refresh: updateGroups,
      measure: clashCore.getDelay,
      publish: setDelay,
      isCurrent: () =>
          context.mounted && _ref.read(currentProfileIdProvider) == profile,
    );
  }

  String? getSelectedProxyName(groupName) =>
      _ref.read(getSelectedProxyNameProvider(groupName));

  void updateCurrentGroupName(String groupName) {
    final profile = _ref.read(currentProfileProvider);
    if (profile == null || profile.currentGroupName == groupName) {
      return;
    }
    setProfile(
      profile.copyWith(currentGroupName: groupName),
    );
  }

  Future<void> updateClashConfig() async {
    final commonScaffoldState = globalState.homeScaffoldKey.currentState;
    if (commonScaffoldState?.mounted != true) return;
    await commonScaffoldState?.loadingRun(() async {
      await _updateClashConfig();
    });
  }

  /// Flip the core's external-controller API on/off for a zashboard session
  /// (see openZashboard / ZashboardWebViewPage). Reuses the same updateConfig
  /// path as the manual toggle, so the core brings the API listener up/down
  /// live. updateConfig does NOT recompute effectiveExternalController (that's
  /// the applyProfile path), so set it here too — the zashboard URL reads it.
  Future<void> setExternalControllerEnabled(bool enable) async {
    _ref.read(patchClashConfigProvider.notifier).updateState(
          (state) => state.copyWith(
            externalController: enable
                ? ExternalControllerStatus.open
                : ExternalControllerStatus.close,
          ),
        );
    globalState.effectiveExternalController.value =
        enable ? ExternalControllerStatus.open.value : "";
    await updateClashConfig();
  }

  Future<void> _updateClashConfig() async {
    final updateParams = _ref.read(updateParamsProvider);
    if (await _needsAuthorizedRestart(updateParams.tun.enable)) {
      return restartCore(reason: CoreRestartReason.authorization);
    }
    final realTunEnable = _ref.read(realTunEnableProvider);
    final message = await clashCore.updateConfig(
      updateParams.copyWith.tun(
        enable: realTunEnable,
      ),
    );
    if (message.isNotEmpty) throw message;
  }

  @visibleForTesting
  Future<AuthorizeCode> authorizeCore() => system.authorizeCore();

  Future<bool> _needsAuthorizedRestart(bool enableTun) async {
    final realTunEnable = _ref.read(realTunEnableProvider);
    if (enableTun && !realTunEnable) {
      final code = await authorizeCore();
      switch (code) {
        case AuthorizeCode.success:
          return true;
        case AuthorizeCode.none:
          break;
        case AuthorizeCode.error:
          enableTun = false;
          break;
      }
    }
    _ref.read(realTunEnableProvider.notifier).value = enableTun;
    return false;
  }

  Future<void> setupClashConfig() async {
    final scaffold = globalState.homeScaffoldKey.currentState;
    if (scaffold?.mounted != true) return;
    try {
      await scaffold!.loadingRun(_setupClashConfig, rethrowError: true);
    } on CoreCompatibilityException catch (error) {
      unawaited(_showCoreCompatibilityNotice(error, background: true));
    } on _ProfileCompatibilityCheckSuperseded {
      return;
    } on ProfileResourceException catch (error) {
      globalState.showNotifier(profileErrorMessage(error));
    } catch (error) {
      unawaited(
          globalState.showMessage(message: TextSpan(text: error.toString())));
    }
  }

  Future<void> _setupClashConfig() => _queueConfigSetup(_applyClashConfig);

  Future<void> _queueConfigSetup(Future<void> Function() setup) {
    final op = _configSetup.then((_) => setup());
    _configSetup = op.catchError((_) {});
    return op;
  }

  Future<void> _applyClashConfig({bool usePending = true}) async {
    final requested = _ref.read(currentProfileProvider);
    final pending = requested == null
        ? null
        : ProfileCandidate(File(await appPath.getProfilePath(requested.id)));
    Map<String, dynamic>? staged;
    Profile? candidate;
    if (usePending && pending != null && await pending.exists) {
      staged = await _readProfileCandidate(pending);
      candidate =
          Profile.fromJson(Map<String, dynamic>.from(staged['profile'] as Map))
              .copyWith(overrideData: requested!.overrideData);
      if (candidate.id != requested.id ||
          (staged['source'] != requested.url &&
              candidate.url != requested.url)) {
        await pending.clear();
        staged = null;
        candidate = null;
      }
    }
    if (candidate == null) {
      try {
        final restored = await requested?.checkAndUpdate();
        if (restored != null &&
            _ref.read(currentProfileIdProvider) == requested?.id) {
          setProfile(restored);
        }
        if (!await _verifySelectedCoreCompatibility()) {
          throw const _ProfileCompatibilityCheckSuperseded();
        }
      } on _ProfileCompatibilityCheckSuperseded {
        rethrow;
      } catch (_) {
        _restoreWorkingProfile(requested?.id);
        rethrow;
      }
    }
    final selected = _ref.read(currentProfileProvider);
    if (selected?.id != requested?.id) {
      throw const _ProfileCompatibilityCheckSuperseded();
    }
    bool stillSelected() =>
        _sameCompatibilityProfile(selected) &&
        _ref.read(currentProfileProvider)?.lastUpdateDate ==
            selected?.lastUpdateDate &&
        _ref.read(currentProfileProvider)?.url == selected?.url;

    void handleRejection(String message) {
      if (!stillSelected()) throw const _ProfileCompatibilityCheckSuperseded();
      _restoreWorkingProfile(selected?.id);
      if (message.startsWith(ProfileResourceException.prefix)) {
        throw const ProfileResourceException();
      }
      final compatibility = parseCoreCompatibilityError(message);
      if (compatibility != null) throw compatibility;
    }

    bool unconfirmed(String message) =>
        message == 'setupConfig timed out' ||
        message == 'setupConfig response unavailable' ||
        message == 'setupConfig operation in progress';

    final effectiveProfile = candidate ?? selected;
    final submitted = staged?['operation'] as String?;
    final savedSetup = submitted == null
        ? null
        : SetupParams.fromJson(
            Map<String, dynamic>.from(staged!['setup'] as Map));
    Map<String, dynamic>? evaluatedCandidate = savedSetup?.config;
    if (candidate != null && savedSetup == null) {
      try {
        evaluatedCandidate = await globalState.handleEvaluate(
          await globalState.getProfileConfig(candidate.id,
              candidatePath: pending!.yaml.path),
        );
      } catch (error) {
        if (staged?['operation'] == null) await pending!.clear();
        _restoreWorkingProfile(selected?.id);
        throw SubscriptionStateError(SubscriptionIssue.evaluate, error);
      }
    }

    var patchConfig = _ref.read(patchClashConfigProvider);

    // Keep candidate network settings local. Publishing them here would
    // trigger updateConfig against the live core even if setupConfig fails.
    final overrideNetwork =
        _ref.read(appSettingProvider).overrideNetworkSettings;
    if (!overrideNetwork) {
      patchConfig = await globalState.syncNetworkSettingsFromProvider(
          patchConfig,
          evaluatedCandidate: evaluatedCandidate);
    }

    // gektusclashx-android-secure header: on Android, when the current profile
    // declares "androidsecure: true", force mixedPort=0 on the Dart-side
    // ClashConfig so that all downstream providers (coreStateProvider,
    // proxyStateProvider, http.handleFindProxy) observe the disabled inbound
    // and behave consistently with patchRawConfig's forced override. Applied
    // after syncFromProvider so it overrides both user and provider values.
    final secure = Platform.isAndroid &&
        (effectiveProfile?.subscriptionHeaders.androidSecure ?? false);
    if (secure) patchConfig = patchConfig.copyWith(mixedPort: 0);

    final ({SetupParams params, VoidCallback publishView}) setup;
    if (savedSetup == null) {
      if (await _needsAuthorizedRestart(patchConfig.tun.enable)) {
        // This operation owns _configSetup. Calling restartCore() here would
        // enqueue applyProfile behind itself. Revalidate and apply in this
        // same queue slot, before resuming any previously running listeners.
        return _restartCore(
            reason: CoreRestartReason.authorization,
            restore: () async {
              _ref.read(realTunEnableProvider.notifier).value = true;
              if (!stillSelected()) {
                throw const _ProfileCompatibilityCheckSuperseded();
              }
              await _applyClashConfig(usePending: usePending);
            });
      }
      final realTunEnable = _ref.read(realTunEnableProvider);
      try {
        setup = await globalState.getSetupParams(
          pathConfig: patchConfig.copyWith.tun(enable: realTunEnable),
          candidate: candidate,
          evaluatedCandidate: evaluatedCandidate,
        );
      } catch (_) {
        _restoreWorkingProfile(selected?.id);
        rethrow;
      }
    } else {
      setup = (params: savedSetup, publishView: () {});
    }
    final params = setup.params;
    // Use the settings that will take effect on success. The core compares
    // actual profile IDs, including when attaching to an existing Android VPN.
    final headers = effectiveProfile?.subscriptionHeaders;
    final settings = staged?['new-import'] == true &&
            headers?.apply == SubscriptionApply.once
        ? headers!.settings
        : headers?.managedSettings;
    final personal = _ref.read(appSettingProvider);
    final closeConnections =
        (settings?.applyTo(personal) ?? personal).closeConnections;
    String? confirmedOperation;
    String? snapshotKey;
    var liveReceipt = true;
    if (!stillSelected()) {
      throw const _ProfileCompatibilityCheckSuperseded();
    }
    if (staged != null && candidate != null) {
      final previousOperation = submitted;
      if (previousOperation != null) {
        final requestProfile = candidate.id;
        if (params.profileId != requestProfile) {
          throw SubscriptionStateError(SubscriptionIssue.profileMismatch);
        }
        Future<List<String>> readReceipt() async =>
            (await clashCore.getAppliedSetup(profileId: requestProfile))
                .split('/');
        var fields = await readReceipt();
        final saved = staged['snapshot-saved'] == true
            ? true
            : staged['confirmed'] == true
                ? await clashLib?.hasSavedSetup(
                    previousOperation, requestProfile)
                : false;
        if (staged['complete'] == true) {
          await pending!.clear();
          if (fields.length == 3 && fields[1] == previousOperation) return;
          return _applyClashConfig(usePending: false);
        }
        if (saved != true &&
            fields.length == 3 &&
            fields[0] == staged['core'] &&
            fields[1] != previousOperation &&
            fields[2] != previousOperation) {
          await clashCore.cancelSetup(previousOperation);
          fields = await readReceipt();
        }
        liveReceipt = fields.length == 3 && fields[1] == previousOperation;
        if (liveReceipt || saved == true) {
          confirmedOperation = previousOperation;
          snapshotKey = previousOperation;
        } else {
          if (fields.length == 3 &&
              (fields[2] == previousOperation || fields[0] != staged['core']) &&
              (clashLib == null || saved == false)) {
            await _restoreSubscription(pending!, staged);
            await pending.clear();
            if (staged['new-import'] == true && !await candidate.check()) {
              await _discardRejectedImport(
                  candidate.id, staged['previous-profile-id'] as String?);
              return;
            }
            return _applyClashConfig(usePending: false);
          }
          throw SubscriptionStateError(SubscriptionIssue.recoveryUnconfirmed);
        }
      } else {
        final core = await clashCore.getAppliedSetup();
        if (core.isEmpty || !stillSelected()) {
          throw const _ProfileCompatibilityCheckSuperseded();
        }
        final operation = utils.id;
        confirmedOperation = operation;
        snapshotKey = operation;
        final session = core.split('/').first;
        await _writeProfileCandidate(pending!, {
          ...staged,
          'core': session,
          'operation': operation,
          'setup': params.toJson(),
          'original': staged['original'] ?? selected?.toJson(),
        });
        // A profile switch before dispatch leaves a staged candidate.
        if (!stillSelected()) {
          await _writeProfileCandidate(pending, staged);
          throw const _ProfileCompatibilityCheckSuperseded();
        }
        _submittedSetup = (profile: candidate.id, operation: operation);
        final String message;
        try {
          message = await clashCore.setupConfig(params,
              operationId: operation,
              snapshotKey: operation,
              closeConnections: closeConnections);
        } finally {
          _submittedSetup = null;
        }
        if (message.isNotEmpty) {
          if (unconfirmed(message)) {
            final actual =
                (await clashCore.getAppliedSetup(profileId: candidate.id))
                    .split('/');
            if (actual.length == 3 && actual[2] == operation) {
              await _restoreSubscription(
                  pending, await _readProfileCandidate(pending));
              await pending.clear();
              _restoreWorkingProfile(candidate.id);
              throw SubscriptionStateError(SubscriptionIssue.coreRejected);
            }
            if (actual.length != 3 || actual[1] != operation) {
              throw SubscriptionStateError(switch (message) {
                'setupConfig timed out' => SubscriptionIssue.setupTimeout,
                'setupConfig operation in progress' =>
                  SubscriptionIssue.setupPending,
                _ => SubscriptionIssue.setupUnavailable,
              });
            }
          } else {
            await _restoreSubscription(
                pending, await _readProfileCandidate(pending));
            await pending.clear();
            handleRejection(message);
            throw SubscriptionStateError(SubscriptionIssue.coreRejected);
          }
        }
        final receipt =
            (await clashCore.getAppliedSetup(profileId: candidate.id))
                .split('/');
        if (receipt.length != 3 || receipt[1] != operation) {
          throw SubscriptionStateError(SubscriptionIssue.receiptMismatch);
        }
      }
      final live = _ref.read(profilesProvider).getProfile(candidate.id);
      if (live == null || live.url != selected?.url) {
        throw const _ProfileCompatibilityCheckSuperseded();
      }
      final journal = {
        ...await _readProfileCandidate(pending!),
        'confirmed': true
      };
      await _writeProfileCandidate(pending, journal);
      final approved = candidate;
      await finishProfilePublication(
        saveSnapshot: () async {
          if (journal['snapshot-saved'] == true) return;
          if (!stillSelected()) {
            throw const _ProfileCompatibilityCheckSuperseded();
          }
          if (liveReceipt) {
            await _persistColdStartParams(
              params,
              stillSelected,
              operationId: confirmedOperation,
              snapshotKey: snapshotKey,
              state: globalState.getCoreState().copyWith(
                    currentProfileName:
                        live.label ?? approved.label ?? approved.id,
                  ),
            );
          }
          journal['snapshot-saved'] = true;
          await _writeProfileCandidate(pending, journal);
        },
        replaceYaml: pending.commit,
        saveMetadata: () async {
          _publishSubscription(approved);
          if (!await preferences.saveConfig(globalState.config)) {
            await _restoreSubscription(pending, journal);
            throw SubscriptionStateError(SubscriptionIssue.saveMetadata);
          }
        },
        saveSettings: () async {
          if (_ref.read(currentProfileIdProvider) != approved.id) {
            throw const _ProfileCompatibilityCheckSuperseded();
          }
          if (journal['new-import'] == true) {
            await _applyImportDefaults(approved);
          }
          applyConfirmedProfileHeaders(approved);
          if (!await preferences.saveConfig(globalState.config)) {
            throw SubscriptionStateError(SubscriptionIssue.saveSettings);
          }
        },
        markComplete: () =>
            _writeProfileCandidate(pending, {...journal, 'complete': true}),
        clearJournal: pending.clear,
      );
      commonPrint
          .log('subscription published recovered=${previousOperation != null}');
      if (!liveReceipt) return _applyClashConfig(usePending: false);
      if (!_headless &&
          candidate.providerHeaders['x-hwid-not-supported']?.toLowerCase() ==
              'true') {
        _showHwidNotSupportedNotice();
      }
      unawaited(SubscriptionNotificationService.checkAndNotify(candidate)
          .catchError((Object _) {}));
    } else {
      snapshotKey = utils.id;
      final message = await clashCore.setupConfig(params,
          snapshotKey: snapshotKey, closeConnections: closeConnections);
      if (message.isNotEmpty) {
        if (!unconfirmed(message)) handleRejection(message);
        throw StateError(message);
      }
      if (selected != null && stillSelected()) {
        applyConfirmedProfileHeaders(selected);
      }
    }
    final committed = candidate;
    bool appliedProfileStillSelected() => committed == null
        ? stillSelected()
        : _ref.read(currentProfileIdProvider) == committed.id &&
            _ref.read(currentProfileProvider)?.lastUpdateDate ==
                committed.lastUpdateDate;
    _ref.read(runtimeConfigProvider.notifier).state =
        effectiveProfile != null && effectiveProfile.showRuntimeConfig
            ? (id: effectiveProfile.id, config: params.config)
            : null;
    // A poll during a switch may still describe the previous core config.
    _groupsProfileId = effectiveProfile?.id;
    setup.publishView();
    if (appliedProfileStillSelected()) {
      final syncNetwork = !overrideNetwork &&
          !_ref.read(appSettingProvider).overrideNetworkSettings;
      if (secure || syncNetwork) {
        _ref.read(patchClashConfigProvider.notifier).updateState((state) {
          if (!syncNetwork) return state.copyWith(mixedPort: 0);
          return state
              .copyWith(
                ipv6: patchConfig.ipv6,
                allowLan: patchConfig.allowLan,
                mixedPort: patchConfig.mixedPort,
                findProcessMode: patchConfig.findProcessMode,
              )
              .copyWith
              .tun(stack: patchConfig.tun.stack);
        });
      }
    }
    final modified = await _ref.read(
      currentProfileProvider.select(
        (state) => state?.profileLastModified,
      ),
    );
    if (Platform.isAndroid) {
      _appliedAndroidSetup = (
        profileId: effectiveProfile?.id,
        updated: effectiveProfile?.lastUpdateDate,
        params: params
      );
      _scheduleAppRoutingCheck();
      if (!appliedProfileStillSelected()) {
        throw const _ProfileCompatibilityCheckSuperseded();
      }
      if (candidate == null) {
        await _persistColdStartParams(params, appliedProfileStillSelected,
            snapshotKey: snapshotKey);
      }
    }
    lastProfileModified = modified;
  }

  Future _applyProfile({bool silence = false}) async {
    clashCore.requestGc();
    await _setupClashConfig();
    await _refreshProfileState();
  }

  Future<void> _refreshProfileState() async {
    await updateGroups();
    await updateProviders();
    initForegroundCache();
  }

  Future applyProfile({bool silence = false}) async {
    try {
      if (silence) {
        await _applyProfile(silence: true);
      } else {
        final scaffold = globalState.homeScaffoldKey.currentState;
        if (scaffold?.mounted != true) return;
        await scaffold!.loadingRun(
          () => _applyProfile(),
          pageLoadingLabel: _groupsProfileId == null &&
                  _ref.read(currentProfileIdProvider) != null
              ? appLocalizations.preparingProfile
              : null,
          rethrowError: true,
        );
      }
      addCheckIpNumDebounce();
    } on CoreCompatibilityException catch (error) {
      unawaited(_showCoreCompatibilityNotice(error, background: silence));
    } on _ProfileCompatibilityCheckSuperseded {
      return;
    } on ProfileResourceException catch (error) {
      if (silence) rethrow;
      globalState.showNotifier(profileErrorMessage(error));
    } catch (error) {
      if (silence) rethrow;
      unawaited(
          globalState.showMessage(message: TextSpan(text: error.toString())));
    }
  }

  Future<void> handleChangeProfile() async {
    _locationChanges.reset();
    if (!_headless) globalState.dismissNotifier(_locationNotice);
    ++_groupsRefresh;
    _proxyListReceipt = null;
    _delayOrderDirty = false;
    _ref.read(delayDataSourceProvider.notifier).value = {};

    final currentProfileId = _ref.read(currentProfileIdProvider);
    _proxyIntents.retainProfile(currentProfileId);
    _unresolvedProxySwitches
        .removeWhere((key, _) => key.$1 != currentProfileId);
    final pending = _submittedSetup;
    if (pending != null && pending.profile != currentProfileId) {
      unawaited(clashCore.cancelSetup(pending.operation));
    }

    if (_ref.read(currentProfileIdProvider) != currentProfileId) return;
    if (currentProfileId == null ||
        _selectionHandledBySetup != currentProfileId) {
      unawaited(applyProfile());
    }
    _ref.read(logsProvider.notifier).value = FixedList(maxLength);
    _ref.read(requestsProvider.notifier).value = FixedList(maxLength);
    globalState.cacheHeightMap = {};
    globalState.cacheScrollPosition = {};
  }

  void updateBrightness(Brightness brightness) {
    _ref.read(appBrightnessProvider.notifier).value = brightness;
  }

  final _refreshRetries = <String, Timer>{};
  static const _backoff = [Duration(minutes: 1), Duration(minutes: 5)];

  void stopSubscriptionRetries() {
    for (final timer in _refreshRetries.values) {
      timer.cancel();
    }
    _refreshRetries.clear();
  }

  // A reminder may arrive from startup, resume, the timer or WorkManager.
  // Always re-read after waiting, including between entries of a batch.
  Future<bool> _backgroundRefresh(Profile profile, {int attempt = 0}) async {
    if (!context.mounted) return false;
    final live = _ref.read(profilesProvider).getProfile(profile.id);
    if (live == null ||
        !live.realAutoUpdate ||
        live.url != profile.url ||
        live.lastUpdateDate != profile.lastUpdateDate ||
        live.isUpdating ||
        _refreshRetries.containsKey(profile.id)) {
      return false;
    }
    try {
      await updateProfile(live, background: true);
      return false;
    } catch (error) {
      if (!transientSubscriptionFailure(error)) return false;
      if (_headless) return true; // WorkManager owns the retry in this case.
      if (context.mounted && attempt < _backoff.length) {
        _refreshRetries[profile.id] = Timer(_backoff[attempt], () {
          _refreshRetries.remove(profile.id);
          unawaited(_backgroundRefresh(profile, attempt: attempt + 1));
        });
      }
      return false;
    }
  }

  /// Returns true if a headless worker needs to retry a transient failure.
  Future<bool> autoUpdateProfiles(
      {bool onStartup = false, bool currentOnly = false}) async {
    final now = DateTime.now();
    final currentId = _ref.read(currentProfileIdProvider);
    final due = <Profile>[];
    for (final profile in _ref.read(profilesProvider)) {
      if (currentOnly && profile.id != currentId) continue;
      if (!profile.realAutoUpdate || profile.isUpdating) continue;
      if (subscriptionDue(profile, now)) {
        due.add(profile);
      } else if (onStartup && profile.id == currentId) {
        unawaited(Future<void>.delayed(const Duration(seconds: 1), () async {
          if (!context.mounted ||
              _ref.read(currentProfileIdProvider) != profile.id) {
            return;
          }
          await _backgroundRefresh(profile);
        }));
      }
    }
    var retry = false;
    for (final profile in due) {
      if (!context.mounted) break;
      if (await _backgroundRefresh(profile)) retry = true;
    }
    return retry;
  }

  /// Respect the provider's ordering for an explicitly curated GLOBAL.
  List<Group> _applyGlobalGroupOverride(List<Group> groups) {
    final order = globalState.globalGroupOrder.value;
    if (order.isEmpty) return groups;
    final index = groups.indexWhere((g) => g.name == GroupName.GLOBAL.name);
    if (index == -1) return groups;
    final global = groups[index];
    final byName = {for (final p in global.all) p.name: p};
    // Show only real members. A provider can add a live member outside the
    // curated list, in which case the active card must still be reachable.
    final curated = <Proxy>[
      for (final name in {...order, global.realNow})
        if (byName[name] case final Proxy proxy) proxy,
    ];
    if (curated.isEmpty) return groups;
    final result = List<Group>.from(groups);
    result[index] = global.copyWith(all: curated);
    return result;
  }

  ProxyListReceipt? _proxyListReceipt;
  String? _groupsProfileId;
  final _locationChanges = LocationChanges();
  static const _locationNotice = 'location-change';
  String? _promptedGlobalProfile;

  void _reportRemovedLocations(List<Group> groups) {
    if (_headless) return;
    final profile = _ref.read(currentProfileProvider);
    if (profile == null || profile.id != _groupsProfileId) return;
    final changes =
        _locationChanges.observe(profile.id, profile.selectedMap, groups);
    if (changes.isEmpty) return;
    globalState.showNotifier(
      changes.length == 1
          ? appLocalizations.locationRemoved(
              changes.first.name, changes.first.realNow)
          : appLocalizations.locationsRemoved,
      id: _locationNotice,
    );
  }

  ProxyListContext get _proxyListContext => (
        profile: _ref.read(currentProfileIdProvider),
        globalOverride: globalState.globalOverrideEnabled.value,
        declaredGroups: globalState.proxyGroupOrder.value,
        globalMembers: globalState.globalGroupOrder.value,
      );

  Future<void> updateGroups() async {
    final refresh = ++_groupsRefresh;
    final context = _proxyListContext;
    final snapshot =
        _proxyListReceipt?.tokenFor(context, _ref.read(groupsProvider));
    if (snapshot == null) _proxyListReceipt = null;
    try {
      final reply = await retry(
        task: () => clashCore.getProxiesGroups(snapshot: snapshot),
        retryIf: (res) =>
            res.groups?.isEmpty == true &&
            refresh == _groupsRefresh &&
            _proxyListContext == context,
      );

      if (refresh != _groupsRefresh || _proxyListContext != context) return;
      final newGroups = reply.groups;
      if (newGroups == null) {
        if (_proxyListReceipt?.tokenFor(context, _ref.read(groupsProvider)) !=
            snapshot) {
          updateGroupsDebounce();
        } else {
          _recoverProxySwitchesSoon();
        }
        return;
      }
      if (newGroups.isEmpty) {
        commonPrint
            .log("updateGroups: received empty groups, keeping old state");
        return;
      }
      _ref.read(groupsProvider.notifier).value =
          _applyGlobalGroupOverride(newGroups);
      // A headless reload can remove the only usable GLOBAL choice. Prompt
      // once when the UI sees that state, including on a cold start.
      if (!_headless &&
          reply.needsGlobalChoice &&
          _ref.read(patchClashConfigProvider).mode == Mode.global) {
        if (_promptedGlobalProfile != context.profile) {
          _promptedGlobalProfile = context.profile;
          unawaited(changeMode(Mode.global));
        }
      } else {
        _promptedGlobalProfile = null;
        _reportRemovedLocations(newGroups);
      }
      final token = reply.snapshot;
      _proxyListReceipt = token == null
          ? null
          : ProxyListReceipt(token, context, _ref.read(groupsProvider));
      _ref.read(versionProvider.notifier).value =
          _ref.read(versionProvider) + 1;
      _recoverProxySwitchesSoon();
    } catch (e) {
      commonPrint
          .log("updateGroups error: ${diagnosticError(e)}, keeping old groups");
    }
  }

  Future<void> updateProfiles() async {
    for (final profile in _ref.read(profilesProvider)) {
      if (profile.type == ProfileType.file) {
        continue;
      }
      await updateProfile(profile);
    }
  }

  Future<void> savePreferences() async {
    commonPrint.log("save preferences");
    await preferences.saveConfig(globalState.config);
  }

  Future<void> _changeProxy({
    required String profile,
    required String group,
    required String proxy,
    required int intent,
    required String revision,
  }) async {
    if (!_isProxyIntentCurrent(profile, group, intent)) return;
    final pending = _submittedSetup;
    if (pending != null) await clashCore.cancelSetup(pending.operation);
    if (!_isProxyIntentCurrent(profile, group, intent)) return;
    final request = <String, Object?>{
      'operation-id': utils.id,
      'profile-id': profile,
      'group-name': group,
      'proxy-name': proxy,
      'revision': revision,
      'close-connections':
          _ref.read(effectiveAppSettingProvider).closeConnections,
    };
    final reply = await resolveProxySwitch(
      send: () => clashCore.proxySwitch(request),
      lookup: () => clashCore.proxySwitch({...request, 'query': true}),
    );
    await _finishProxySwitch(profile, group, intent, request, reply);
  }

  Future<void> _finishProxySwitch(String profile, String group, int intent,
      Map<String, Object?> request, ProxySwitchResult? reply) async {
    if (!_isProxyIntentCurrent(profile, group, intent)) return;
    final key = (profile, group);
    commonPrint.log(proxySwitchDiagnostic(reply));
    if (reply == null ||
        reply.status == 'unknown' ||
        reply.status == 'pending' ||
        reply.cleanup == 'closing') {
      _unresolvedProxySwitches[key] = (intent: intent, request: request);
      globalState.showNotifier('Proxy selection confirmation is pending');
      return;
    }
    _unresolvedProxySwitches.remove(key);
    _finishProxyIntent(profile, group, intent);
    if (!reply.accepted) {
      globalState.showNotifier(reply.error ?? 'Proxy selection was superseded');
      if (reply.status != 'rejected' || reply.revision != request['revision']) {
        unawaited(updateGroups());
        return;
      }
    }
    // A rejection for the current group can still confirm the earlier choice
    // when a newer intent arrived while the earlier response was in flight.
    ++_groupsRefresh;
    _proxyListReceipt = null;
    final groups = _ref.read(groupsProvider);
    _ref.read(groupsProvider.notifier).value = [
      for (final item in groups)
        item.name == group
            ? item.copyWith(now: reply.current, fixed: reply.selected)
            : item,
    ];
    _ref.read(profilesProvider.notifier).updateProfile(
        profile,
        (value) => value.copyWith(
            selectedMap: {...value.selectedMap, group: reply.selected}));
    try {
      if (!await preferences.saveConfig(globalState.config)) {
        globalState.showNotifier('Could not save proxy selection');
      }
    } catch (_) {
      globalState.showNotifier('Could not save proxy selection');
    }
    final lib = clashLib;
    if (lib != null && reply.snapshotKey.isNotEmpty) {
      await _queueColdStartWrite(() async {
        final saved = await lib.saveProxySelection(
          profile: profile,
          snapshotKey: reply.snapshotKey,
          group: group,
          selected: reply.selected,
        );
        if (!saved) {
          globalState.showNotifier(
              'Could not save the proxy selection for autonomous start');
        }
      });
    }
    if (reply.cleanup == 'close-failed') {
      globalState.showNotifier(
          'Proxy changed, but some connections could not be closed');
    }
    if (reply.routeChanged) addCheckIpNumDebounce();
    unawaited(updateGroups());
  }

  Future<void> _recoverProxySwitches() async {
    final current = _ref.read(currentProfileIdProvider);
    final pending = _unresolvedProxySwitches.entries
        .where((entry) => entry.key.$1 == current)
        .toList();
    for (final entry in pending) {
      final (profile, group) = entry.key;
      final value = entry.value;
      final result =
          await clashCore.proxySwitch({...value.request, 'query': true});
      await _finishProxySwitch(
          profile, group, value.intent, value.request, result);
    }
  }

  Future<void> handleBackOrExit() async {
    if (_ref.read(backBlockProvider)) {
      return;
    }
    // Android: the back gesture must never shut the core down while the tunnel
    // is up — the FGS + TUN are designed to outlive the UI, and handleExit()
    // would kill the executor under a live VPN icon (blackholed traffic).
    // Background the activity instead, regardless of minimizeOnExit.
    if (Platform.isAndroid && globalState.isStart) {
      await system.back();
      return;
    }
    if (_ref.read(effectiveAppSettingProvider).minimizeOnExit) {
      if (system.isDesktop) {
        savePreferencesDebounce();
      }
      await system.back();
    } else {
      await handleExit();
    }
  }

  void backBlock() {
    _ref.read(backBlockProvider.notifier).value = true;
  }

  void unBackBlock() {
    _ref.read(backBlockProvider.notifier).value = false;
  }

  Future<void> handleExit() async {
    try {
      await _prepareForExit();
    } finally {
      await system.exit();
    }
  }

  // AppKit must receive a termination reply after cleanup for Sparkle to
  // replace the app and relaunch it. Only ordinary exits call system.exit().
  Future<void> _prepareForExit() async {
    await Future.any([
      Future(() async {
        try {
          if (Platform.isWindows) {
            final geometry = await window?.captureNormalGeometry();
            if (geometry != null) {
              _ref.read(windowSettingProvider.notifier).value = geometry;
            }
          }
          await savePreferences();
        } catch (_) {}
        try {
          await system.setMacOSDns(true);
        } catch (_) {}
        try {
          await proxy?.stopProxy();
        } catch (_) {}
        try {
          await clashCore.shutdown();
        } catch (_) {}
        try {
          await clashService?.destroy();
        } catch (_) {}
      }),
      Future.delayed(const Duration(seconds: 8)),
    ]);
  }

  Future<void> handleRestart() async {
    commonPrint.log("Starting application restart...");

    // Stop the current core BEFORE relaunching so the new instance can connect
    // cleanly: a core that survives the restart (notably the Windows helper-started
    // process) keeps the socket/binary busy and blocks the fresh core from binding
    // or replacing the updated .exe. Guarded by a timeout so the restart can't hang.
    await Future.any([
      Future(() async {
        try {
          await proxy?.stopProxy();
        } catch (_) {}
        try {
          await clashCore.shutdown();
        } catch (_) {}
        try {
          await clashService?.destroy();
        } catch (_) {}
      }),
      Future.delayed(const Duration(seconds: 3)),
    ]);

    if (Platform.isLinux || Platform.isMacOS || Platform.isWindows) {
      final executablePath = Platform.resolvedExecutable;
      commonPrint.log("Launching new process: $executablePath");

      try {
        await Process.start(
          executablePath,
          [],
          mode: ProcessStartMode.detached,
        );
        commonPrint.log("New process started, exiting old process...");
      } catch (e) {
        commonPrint.log("Failed to start new process: $e");
        return;
      }
    }

    system.exit();
  }

  Future handleClear() async {
    try {
      // Stop proxy/VPN first
      await globalState.handleStop();
      commonPrint.log("stopped proxy/VPN");

      // Stop core
      await clashCore.shutdown();
      commonPrint.log("shutdown core");

      // Wait a bit for all file handles to close
      await Future.delayed(const Duration(milliseconds: 500));

      // Clear preferences
      await preferences.clearPreferences();
      commonPrint.log("cleared preferences");

      // Get paths
      final homePath = await appPath.homeDirPath;
      final profilesPath = await appPath.profilesPath;

      // Delete profiles directory
      final profilesDir = Directory(profilesPath);
      if (await profilesDir.exists()) {
        try {
          await profilesDir.delete(recursive: true);
          commonPrint.log("deleted profiles directory");
        } catch (e) {
          commonPrint.log("failed to delete profiles directory: $e");
        }
      }

      // Delete cache and temporary files
      final filesToDelete = [
        'cache.db',
        'libCachedImageData.json',
        'GektusClashX.lock',
      ];

      for (final fileName in filesToDelete) {
        final file = File(join(homePath, fileName));
        if (await file.exists()) {
          try {
            await file.delete();
            commonPrint.log("deleted $fileName");
          } catch (e) {
            commonPrint.log("failed to delete $fileName: $e");
          }
        }
      }

      // Reset config
      globalState.config = const Config(
        themeProps: defaultThemeProps,
      );

      commonPrint.log("handleClear completed");

      // Close file logger to release file handles (MUST be last step)
      await fileLogger.dispose();
    } catch (e) {
      commonPrint.log("handleClear error: $e");
      await fileLogger.dispose();
      rethrow;
    }
  }

  Future<void> autoCheckUpdate() async {
    await _initializeAutoCheckUpdate();
    if (Platform.isMacOS) {
      macOSUpdater.bind(_prepareForExit);
      Future<void> configure() async {
        try {
          await macOSUpdater.configure(
            automatic: _ref.read(effectiveAppSettingProvider).autoCheckUpdate,
            channel: _ref.read(appSettingProvider).updateChannel,
          );
        } catch (error) {
          commonPrint.log('Sparkle configuration failed: $error');
        }
      }

      _ref
        ..listenManual(
          effectiveAppSettingProvider.select((s) => s.autoCheckUpdate),
          (_, __) => unawaited(configure()),
        )
        ..listenManual(
          appSettingProvider.select((s) => s.updateChannel),
          (_, __) => unawaited(configure()),
        );
      await configure();
      return;
    }
    if (!_ref.read(effectiveAppSettingProvider).autoCheckUpdate) return;
    try {
      await checkAppUpdate();
    } catch (error) {
      commonPrint.log('Automatic app update check failed: $error');
    }
  }

  Future<void> _initializeAutoCheckUpdate() async {
    if (!Platform.isAndroid && !system.isDesktop) return;

    final prefs = await SharedPreferences.getInstance();
    final initializationKey = Platform.isAndroid
        ? _androidAutoCheckUpdateDefaultKey
        : _desktopAutoCheckUpdateDefaultKey;
    if (prefs.getBool(initializationKey) == true) return;

    final settings = _ref.read(appSettingProvider);
    final headers = globalState.config.currentProfile?.subscriptionHeaders;
    final importedDefault = headers?.apply == SubscriptionApply.once &&
        headers!.settings.containsKey(SubscriptionSetting.autoCheckUpdate);

    if (!importedDefault &&
        !settings.overrideProviderSettings &&
        !settings.autoCheckUpdate) {
      _ref.read(appSettingProvider.notifier).updateState(
            (state) => state.copyWith(autoCheckUpdate: true),
          );
      await savePreferences();
    }

    await prefs.setBool(initializationKey, true);
  }

  Future<void> installAppUpdate() async {
    if (!Platform.isMacOS) return installAndroidAppUpdate();
    try {
      await macOSUpdater.checkOrInstall();
    } on PlatformException {
      globalState.showNotifier(appLocalizations.appUpdateInstallFailed);
    }
  }

  Future<void> openAppUpdateDownload() async {
    final current = appUpdateState.value;
    if (!system.isDesktop || current == null) return;

    final target = current.downloadUri ??
        Uri.https('github.com', '/$repository/releases/tag/${current.version}');
    await launchUrl(Uri.parse(globalState.githubUrl(target.toString())));
  }

  Future<void> downloadAndroidAppUpdate() async {
    final current = appUpdateState.value;
    if (!Platform.isAndroid || current == null) return;

    final generation = _appUpdateGeneration;
    final cancelToken = CancelToken();
    _androidAppUpdateCancelToken?.cancel();
    _androidAppUpdateCancelToken = cancelToken;
    appUpdateState.value = AppUpdateState(
      release: current.release,
      phase: AppUpdatePhase.downloading,
    );
    try {
      final apk = await androidAppUpdater.download(
        current.release,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          if (generation != _appUpdateGeneration || cancelToken.isCancelled) {
            return;
          }
          appUpdateState.value = AppUpdateState(
            release: current.release,
            phase: AppUpdatePhase.downloading,
            progress: total > 0 ? received / total : null,
          );
        },
      );
      if (generation != _appUpdateGeneration || cancelToken.isCancelled) return;
      appUpdateState.value = AppUpdateState(
        release: current.release,
        phase: AppUpdatePhase.readyToInstall,
        apk: apk,
      );
    } on AndroidAppUpdateException catch (error) {
      if (generation != _appUpdateGeneration) return;
      if (error.code == AndroidAppUpdateError.cancelled) {
        appUpdateState.value = AppUpdateState.available(current.release);
        return;
      }
      final cause = error.cause;
      final causeSummary = cause is DioException
          ? '${cause.type.name}, status ${cause.response?.statusCode ?? '-'}'
          : cause?.runtimeType.toString() ?? '-';
      commonPrint.log(
        'Android app update failed: ${error.code.name}, cause $causeSummary',
      );
      final failure = switch (error.code) {
        AndroidAppUpdateError.assetNotFound => AppUpdateFailure.assetNotFound,
        AndroidAppUpdateError.checksumNotFound ||
        AndroidAppUpdateError.checksumMismatch =>
          AppUpdateFailure.verificationFailed,
        AndroidAppUpdateError.downloadFailed => AppUpdateFailure.downloadFailed,
        AndroidAppUpdateError.cancelled => AppUpdateFailure.downloadFailed,
      };
      appUpdateState.value = AppUpdateState(
        release: current.release,
        phase: AppUpdatePhase.failed,
        failure: failure,
      );
    } catch (error) {
      if (generation != _appUpdateGeneration) return;
      commonPrint.log('Android app update download failed: $error');
      appUpdateState.value = AppUpdateState(
        release: current.release,
        phase: AppUpdatePhase.failed,
        failure: AppUpdateFailure.downloadFailed,
      );
    } finally {
      if (identical(_androidAppUpdateCancelToken, cancelToken)) {
        _androidAppUpdateCancelToken = null;
      }
    }
  }

  void cancelAndroidAppUpdateDownload() {
    _androidAppUpdateCancelToken?.cancel();
  }

  Future<void> installAndroidAppUpdate() async {
    final current = appUpdateState.value;
    final apk = current?.apk;
    if (!Platform.isAndroid || current == null || apk == null) return;

    final generation = _appUpdateGeneration;
    appUpdateState.value = AppUpdateState(
      release: current.release,
      phase: AppUpdatePhase.installing,
      apk: apk,
    );
    try {
      final installerStarted = await app?.installApk(apk.path) ?? false;
      if (generation != _appUpdateGeneration) return;
      appUpdateState.value = AppUpdateState(
        release: current.release,
        phase: installerStarted
            ? AppUpdatePhase.readyToInstall
            : AppUpdatePhase.failed,
        apk: apk,
        failure: installerStarted ? null : AppUpdateFailure.permissionDenied,
      );
    } on PlatformException catch (error) {
      commonPrint.log(
        'Android app update install failed (${error.code}): ${error.message}',
      );
      final failure = switch (error.code) {
        'APK_INVALID' => AppUpdateFailure.invalidPackage,
        'INSTALL_PERMISSION_FAILED' => AppUpdateFailure.permissionDenied,
        _ => AppUpdateFailure.installerUnavailable,
      };
      if (generation != _appUpdateGeneration) return;
      appUpdateState.value = AppUpdateState(
        release: current.release,
        phase: AppUpdatePhase.failed,
        apk: apk,
        failure: failure,
      );
    } catch (error) {
      commonPrint.log('Android app update install failed: $error');
      if (generation != _appUpdateGeneration) return;
      appUpdateState.value = AppUpdateState(
        release: current.release,
        phase: AppUpdatePhase.failed,
        apk: apk,
        failure: AppUpdateFailure.installerUnavailable,
      );
    }
  }

  Future<void> _handlePreference() async {
    if (await preferences.isInit) {
      return;
    }
    final res = await globalState.showMessage(
      title: appLocalizations.tip,
      message: TextSpan(text: appLocalizations.cacheCorrupt),
    );
    if (res == true) {
      final file = File(await appPath.sharedPreferencesPath);
      final isExists = await file.exists();
      if (isExists) {
        await file.delete();
      }
    }
    await handleExit();
  }

  Future<void> _attachCore() async {
    final isInit =
        await startupStage('core.attach', () async => clashCore.isInit);
    if (!isInit) {
      final initialized = await startupStage('core.initialize', clashCore.init);
      if (!initialized && system.isDesktop) {
        throw _CoreUnavailable();
      }
      final ready = await startupStage(
          'core.state', () => clashCore.setState(globalState.getCoreState()));
      if (!ready && system.isDesktop) {
        throw _CoreUnavailable();
      }
    }
    commonPrint
        .log('core attach reused=$isInit detailedLogs=$detailedLogsEnabled');
    // Re-assert the log subscription on every attach. startLog() lives inside
    // clashCore.init(), which is skipped above when the core is already
    // initialised — e.g. after a headless tile/always-on cold-start the core is
    // isInit==true with no log subscriber, so Logs would stay empty until a full
    // process kill. startLog/stopLog are idempotent (resubscribe), so re-issuing
    // on every launch/attach is safe and fixes empty Logs without re-init.
    if (detailedLogsEnabled) {
      clashCore.startLog();
    } else {
      clashCore.stopLog();
    }
  }

  Future<void> _initCore() async {
    await _attachCore();
    await startupStage('core.profile', () async {
      await applyProfile(silence: true);
    });
  }

  void handleVpnAccessControlChange() {
    final lib = clashLib;
    if (lib == null) return;
    unawaited(_queueColdStartWrite(lib.updateSavedAccessControl));
    _scheduleAppRoutingCheck();
  }

  void handleVpnRoutingRunState({required bool running}) {
    if (running) {
      _scheduleAppRoutingCheck();
    } else {
      _appRoutingCheckGeneration++;
      debouncer.cancel(FunctionTag.vpnAppRouting);
      _updateAppRoutingWarning(pending: false);
    }
  }

  void handleVpnPackageChange(String packageName) {
    if (!globalState.isStart) return;
    final tun = _appliedAndroidSetup?.params.config['tun'];
    bool contains(Object? packages) =>
        packages is List && packages.contains(packageName);
    final user = globalState.config.vpnProps.accessControl;
    if ((tun is Map &&
            (contains(tun['include-package']) ||
                contains(tun['exclude-package']))) ||
        (user.enable && contains(user.currentList))) {
      _scheduleAppRoutingCheck();
    }
  }

  void _scheduleAppRoutingCheck() {
    final lib = clashLib;
    final applied = _appliedAndroidSetup;
    final generation = ++_appRoutingCheckGeneration;
    if (lib == null || applied == null || !globalState.isStart) return;
    debouncer.call(FunctionTag.vpnAppRouting, () async {
      if (generation != _appRoutingCheckGeneration || !globalState.isStart) {
        return;
      }
      final changed = await lib.hasAppRoutingChange();
      if (changed != null &&
          generation == _appRoutingCheckGeneration &&
          globalState.isStart) {
        _updateAppRoutingWarning(pending: changed);
      }
    });
  }

  void _updateAppRoutingWarning({required bool pending}) {
    if (pending == _appRoutingWarningPending) return;
    _appRoutingWarningPending = pending;
    if (pending) {
      globalState.showNotifier(appLocalizations.vpnTip, id: _appRoutingNotice);
    } else {
      globalState.dismissNotifier(_appRoutingNotice);
    }
  }

  Future<void> _queueColdStartWrite(Future<void> Function() write) {
    final operation = _coldStartWrites.then((_) => write());
    _coldStartWrites = operation.catchError((_) {});
    return operation;
  }

  Future<void> _persistColdStartParams(
      SetupParams applied, bool Function() stillSelected,
      {String? operationId, String? snapshotKey, CoreState? state}) async {
    final lib = clashLib;
    if (lib == null) return;
    try {
      final homeDir = await appPath.homeDirPath;
      final version = await system.version;
      await _queueColdStartWrite(() async {
        if (!stillSelected()) {
          if (operationId != null) {
            throw const _ProfileCompatibilityCheckSuperseded();
          }
          return;
        }
        var snapshot = applied;
        if (snapshotKey != null && applied.profileId != null) {
          final live = await clashCore.proxySwitch({
            'query': true,
            'profile-id': applied.profileId,
          });
          if (live?.snapshotKey != snapshotKey || !stillSelected()) {
            throw const _ProfileCompatibilityCheckSuperseded();
          }
          if (live != null) {
            snapshot = applied.copyWith(
                selectedMap: {...applied.selectedMap, ...live.selections});
          }
        }
        final saved = await lib.saveParamsForColdStart(
          operationId: operationId,
          snapshotKey: snapshotKey,
          initParams: InitParams(homeDir: homeDir, version: version),
          setupParams: snapshot,
          state: state ?? globalState.getCoreState(),
        );
        if (!saved) {
          throw SubscriptionStateError(SubscriptionIssue.saveSnapshot);
        }
      });
    } catch (e) {
      if (operationId != null) rethrow;
      commonPrint.log('Could not save autonomous configuration');
    }
  }

  Future<void> _recoverSelectedSubscription() async {
    final selected = _ref.read(currentProfileIdProvider);
    if (selected == null) return;
    try {
      final candidate =
          ProfileCandidate(File(await appPath.getProfilePath(selected)));
      if (await candidate.exists &&
          (await _readProfileCandidate(candidate))['operation'] != null &&
          _ref.read(currentProfileIdProvider) == selected) {
        await _setupClashConfig();
      }
    } catch (error) {
      commonPrint
          .log('Subscription recovery is pending: ${diagnosticError(error)}');
    }
  }

  Future<void> init() async {
    if (Platform.isWindows) {
      await window?.applyStartupVisibility(
          silentLaunch: _ref.read(effectiveAppSettingProvider).silentLaunch);
    } else {
      FlutterError.onError = (details) {
        commonPrint.log(details.stack.toString());
      };
    }
    String? pendingCompatibilityError;
    if (Platform.isAndroid) {
      await androidAppUpdater.cleanup();
      pendingCompatibilityError = await app?.takeCoreCompatibilityError();
    }
    if (Platform.isWindows) {
      try {
        await startupStage('tray.init', updateTray);
      } catch (error) {
        startupLog('tray unavailable: $error');
      }
    } else {
      await updateTray();
    }
    // Desktop only (clashService is null on Android): on an unexpected core-process
    // death, respawn it AND re-init/re-apply (and re-start the tunnel if it was up).
    clashService?.onCoreCrash =
        (_) => restartCore(reason: CoreRestartReason.recovery);
    var coreUnavailable = false;
    try {
      await startupStage('core.init', _initCore);
    } on _CoreUnavailable {
      coreUnavailable = true;
      commonPrint.log('No core acknowledgement during startup');
    } catch (e) {
      if (Platform.isWindows) {
        windowsStartupError.value =
            'Core initialization failed. See the startup log.';
      }
      commonPrint.log(
          "initCore failed (will retry on profile change): ${diagnosticError(e)}");
    }
    final pending = pendingCompatibilityError == null
        ? null
        : parseCoreCompatibilityError(pendingCompatibilityError);
    if (pending != null) {
      // An app/core update may already have resolved the persisted refusal.
      try {
        await ensureCoreCompatibility(pending.minimum,
            readVersion: clashCore.getCoreVersion);
      } on CoreCompatibilityException catch (error) {
        unawaited(_showCoreCompatibilityNotice(error, background: true));
      }
    }
    if (!coreUnavailable) {
      await _recoverSelectedSubscription();
      await startupStage('status.init', _initStatus);
    }
    autoLaunch?.updateStatus(
      _ref.read(effectiveAppSettingProvider).autoLaunch,
    );
    unawaited(autoUpdateProfiles(onStartup: true));
    unawaited(autoCheckUpdate());
    if (!Platform.isMacOS && !Platform.isWindows) {
      if (!_ref.read(effectiveAppSettingProvider).silentLaunch) {
        window?.show();
      } else {
        window?.hide();
      }
    }
    await _handlePreference();
    _ref.read(initProvider.notifier).value = true;
    final pendingMode = globalState.pendingTileMode;
    globalState.pendingTileMode = null;
    if (pendingMode != null) unawaited(changeTileMode(pendingMode));
    if (coreUnavailable) {
      unawaited(showDesktopStartFailure(
        (status: ListenerStatus.unavailable, port: null),
        connectOnRetry: _ref.read(effectiveAppSettingProvider).autoRun,
      ));
    }
  }

  Future<void> _initStatus() async {
    if (Platform.isAndroid) {
      final known = await globalState.updateStartTime();
      if (!known) {
        // Probe failed → tunnel state unknown. Don't drive updateStatus(false):
        // it sends a stop intent that kills a possibly-live VPN service (the
        // classic "opened the app and VPN dropped" on slow-binding OEMs).
        // Leave native state untouched; the resumed-resync picks up the truth.
        addCheckIpNumDebounce();
        return;
      }
    }
    final status = globalState.isStart == true
        ? true
        : _ref.read(effectiveAppSettingProvider).autoRun;

    await updateStatus(status, startup: true);
    if (!status) {
      addCheckIpNumDebounce();
    }
  }

  /// Aligns UI run-state with the native truth after a resume. STOP/START can
  /// be missed while the process is frozen or killed (fire-and-forget tile
  /// channel, lost broadcasts), leaving a ticking "connected" UI over a dead
  /// tunnel — or a "disconnected" UI over a live one. Never sends start/stop
  /// IPC; only local state is touched.
  Future<void> syncVpnStateOnResume() async {
    // A start/stop toggle is mid-flight (e.g. a ~70s startVpn still awaiting VPN
    // consent): its optimistic startTime isn't reflected by getRunTime yet, so
    // re-probing now would null it and tear down a live tunnel's UI. The
    // in-flight op sets the correct run-state on completion, so just skip.
    if (_statusOpInFlight) return;
    final known = await globalState.updateStartTime();
    if (!known) return;
    _recoverProxySwitchesSoon();
    final running = globalState.isStart;
    await StatusBarManager.updateIcon(isConnected: running);
    if (running) {
      globalState.startUpdateTasks();
      startRunTimeTimer();
      _scheduleAppRoutingCheck();
    } else {
      handleVpnRoutingRunState(running: false);
      stopRunTimeTimer();
      globalState.stopUpdateTasks();
      _ref.read(runTimeProvider.notifier).value = null;
      _ref.read(trafficsProvider.notifier).clear();
      _ref.read(totalTrafficProvider.notifier).value = Traffic();
      addCheckIpNumDebounce();
    }
  }

  bool _delayOrderDirty = false;

  void setDelay(Delay delay) {
    if (_ref.read(delayDataSourceProvider)[delay.url]?[delay.name] ==
        delay.value) {
      return;
    }
    _ref.read(delayDataSourceProvider.notifier).setDelay(delay);
    _delayOrderDirty = true;
  }

  void refreshProxyDelayOrder() {
    if (!_delayOrderDirty) return;
    _delayOrderDirty = false;
    if (_ref.read(locationsStyleProvider).sortType == ProxiesSortType.delay) {
      addSortNum();
    }
  }

  void toPage(PageLabel pageLabel) {
    _ref.read(currentPageLabelProvider.notifier).value = pageLabel;
  }

  void initLink() {
    linkManager.initAppLinksListen(
      (url) async {
        if (Platform.isMacOS) await StatusBarManager.showWindow();
        final res = await globalState.showMessage(
          title: "${appLocalizations.add} ${appLocalizations.profile}",
          message: TextSpan(
            children: [
              TextSpan(text: appLocalizations.doYouWantToPass),
              TextSpan(
                text: " $url",
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  decoration: TextDecoration.underline,
                  decorationColor: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        );

        if (res != true) {
          return;
        }
        await addProfileFormURL(url);
      },
    );
  }

  Future<void> addProfileFormURL(String url) async {
    if (globalState.navigatorKey.currentState?.canPop() ?? false) {
      globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    var candidate = url;
    while (true) {
      final scaffold = globalState.homeScaffoldKey.currentState;
      if (scaffold == null || !scaffold.mounted) return;

      try {
        await scaffold.loadingRun(
          () => _addRemoteProfile(candidate),
          title: appLocalizations.addProfile,
          pageLoadingLabel: _ref.read(currentProfileIdProvider) == null
              ? appLocalizations.preparingProfile
              : null,
          rethrowError: true,
        );
        return;
      } on CoreCompatibilityException catch (err) {
        await _showCoreCompatibilityNotice(err);
        return;
      } on SubscriptionDeviceLimitException catch (err) {
        await _showHwidLimitNotice(err);
        return;
      } catch (err) {
        final strings = appLocalizations;
        final message = profileErrorMessage(err);
        commonPrint.log('Add profile failed: ${diagnosticError(err)}');
        final checkLink = await globalState.showCommonDialog<bool>(
          child: Builder(
            builder: (context) => CommonDialog(
              title: strings.profileImportErrorTitle,
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child:
                      Text(MaterialLocalizations.of(context).closeButtonLabel),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(strings.profileImportCheckLink),
                ),
              ],
              child: Text(message),
            ),
          ),
        );
        if (checkLink != true) return;
        final correctedUrl = await globalState.showCommonDialog<String>(
          child: URLFormDialog(initialUrl: candidate),
        );
        if (correctedUrl == null) return;
        candidate = correctedUrl;
      }
    }
  }

  /// Keep the phone informed of the real result, including apply failures.
  /// The first import covers the incomplete home screen. Later imports keep
  /// their own receive dialog open over the existing profile.
  Future<void> addProfileFromUrlForSync(String url) async {
    final scaffold = globalState.homeScaffoldKey.currentState;
    if (_ref.read(currentProfileIdProvider) != null ||
        scaffold == null ||
        !scaffold.mounted) {
      return _addRemoteProfile(url);
    }
    await scaffold.loadingRun(
      () => _addRemoteProfile(url),
      pageLoadingLabel: appLocalizations.preparingProfile,
      rethrowError: true,
    );
  }

  Future<void> _addRemoteProfile(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final shouldSend = prefs.getBool('sendDeviceHeaders') ?? true;
    final draft = Profile.normal(url: url);
    final download = await draft.download(shouldSendHeaders: shouldSend);
    await _importProfile(draft, download.bytes, downloaded: download.profile);
  }

  Future<void> _importProfile(Profile draft, Uint8List bytes,
      {Profile? downloaded}) async {
    await _queueConfigSetup(() async {
      final profile =
          downloaded ?? draft.copyWith(lastUpdateDate: DateTime.now());
      final path = await appPath.getProfilePath(draft.id);
      final pending = ProfileCandidate(File(path));
      final previousId = _ref.read(currentProfileIdProvider);
      try {
        await replaceProfileBytes(pending.yaml, bytes);
        await globalState.getProfileConfig(draft.id,
            candidatePath: pending.yaml.path);
        await _writeProfileCandidate(pending, {
          'source': draft.url,
          'profile': profile.toJson(),
          'new-import': true,
          if (previousId != null) 'previous-profile-id': previousId,
        });
      } catch (_) {
        await pending.clear();
        rethrow;
      }
      try {
        await addProfile(draft.copyWith(label: profile.label), inSetup: true);
        if (!await preferences.saveConfig(globalState.config)) {
          throw SubscriptionStateError(SubscriptionIssue.savePending);
        }
        if (_ref.read(currentProfileIdProvider) != draft.id) {
          throw const _ProfileCompatibilityCheckSuperseded();
        }
        clashCore.requestGc();
        await _applyClashConfig();
        await _refreshProfileState();
        addCheckIpNumDebounce();
      } catch (_) {
        // An operation without a receipt may still be running. Keep its
        // journal for recovery, but never leave a rejected draft selected.
        if (!await draft.check() &&
            (!await pending.exists ||
                (await _readProfileCandidate(pending))['operation'] == null)) {
          await _discardRejectedImport(draft.id, previousId);
        }
        rethrow;
      }
    });
  }

  Future<void> addProfileFormFile() async {
    final platformFile = await globalState.safeRun(picker.pickerFile);
    final bytes = platformFile?.bytes;
    if (bytes == null) return;
    if (!context.mounted) return;
    globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    toPage(PageLabel.dashboard);
    final commonScaffoldState = globalState.homeScaffoldKey.currentState;
    if (commonScaffoldState?.mounted != true) return;
    await commonScaffoldState?.loadingRun(
      () async {
        await Future.delayed(const Duration(milliseconds: 300));
        try {
          await _importProfile(
              Profile.normal(label: platformFile?.name), bytes);
        } on ProfileResourceException catch (error) {
          globalState.showNotifier(profileErrorMessage(error));
        } catch (error) {
          commonPrint.log('File import failed: ${diagnosticError(error)}');
          globalState.showNotifier(appLocalizations.profileImportErrorTitle);
        }
      },
      title: appLocalizations.addProfile,
      pageLoadingLabel: _ref.read(currentProfileIdProvider) == null
          ? appLocalizations.preparingProfile
          : null,
    );
  }

  Future<void> addProfileFormQrCode() async {
    final url = await globalState.safeRun(picker.pickerConfigQRCode);
    if (url == null) return;
    await addProfileFormURL(url);
  }

  void updateViewSize(Size size) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ref.read(viewSizeProvider.notifier).value = size;
    });
  }

  void setProvider(ExternalProvider? provider) {
    _ref.read(providersProvider.notifier).setProvider(provider);
  }

  List<Proxy> _sortOfName(List<Proxy> proxies) => List.of(proxies)
    ..sort(
      (a, b) => utils.sortByChar(
        utils.getPinyin(a.name),
        utils.getPinyin(b.name),
      ),
    );

  List<Proxy> _sortOfDelay({
    required List<Proxy> proxies,
    String? testUrl,
  }) =>
      List.of(proxies)
        ..sort(
          (a, b) {
            final aDelay = _ref.read(getDelayProvider(
              proxyName: a.name,
              testUrl: testUrl,
            ));
            final bDelay = _ref.read(
              getDelayProvider(
                proxyName: b.name,
                testUrl: testUrl,
              ),
            );
            // null (untested) and -1 (failed) are equivalent "no delay"
            // sentinels: map both to the same rank so the comparator stays
            // antisymmetric (compare(a,b) == -compare(b,a)) and they sort to
            // the end together.
            if (aDelay == null || aDelay == -1) {
              return (bDelay == null || bDelay == -1) ? 0 : 1;
            }
            if (bDelay == null || bDelay == -1) {
              return -1;
            }
            return aDelay.compareTo(bDelay);
          },
        );

  List<Proxy> getSortProxies(List<Proxy> proxies, [String? url]) =>
      switch (_ref.read(locationsStyleProvider).sortType) {
        ProxiesSortType.none => proxies,
        ProxiesSortType.delay => _sortOfDelay(
            proxies: proxies,
            testUrl: url,
          ),
        ProxiesSortType.name => _sortOfName(proxies),
      };

  Future<Null> clearEffect(String profileId) async {
    final profilePath = await appPath.getProfilePath(profileId);
    final providersDirPath = await appPath.getProvidersDirPath(profileId);
    return Isolate.run(() async {
      final profileFile = File(profilePath);
      await ProfileCandidate(profileFile).clear();
      final isExists = await profileFile.exists();
      if (isExists) {
        await profileFile.delete(recursive: true);
      }
      final providersDirectory = Directory(providersDirPath);
      if (await providersDirectory.exists()) {
        await providersDirectory.delete(recursive: true);
      }
    });
  }

  void updateTun() {
    _ref.read(patchClashConfigProvider.notifier).updateState(
          (state) => state.copyWith.tun(enable: !state.tun.enable),
        );
  }

  void updateSystemProxy() {
    _ref.read(networkSettingProvider.notifier).updateState(
          (state) => state.copyWith(
            systemProxy: !state.systemProxy,
          ),
        );
  }

  void _applyCustomViewSettings(Profile profile, {required bool isAndroidTV}) {
    final proxiesView = profile.providerHeaders['gektusclashx-view'];
    if (proxiesView == null || proxiesView.isEmpty) return;
    _ref.read(proxiesStyleSettingProvider.notifier).updateState(
          (current) => applyProxiesViewHeader(
            current,
            proxiesView,
            isAndroidTV: isAndroidTV,
          ),
        );
  }

  Future<List<Package>> getPackages() async {
    if (_ref.read(isMobileViewProvider)) {
      await Future.delayed(commonDuration);
    }
    if (_ref.read(packagesProvider).isEmpty) {
      _ref.read(packagesProvider.notifier).value =
          await app?.getPackages() ?? [];
    }
    return _ref.read(packagesProvider);
  }

  Future<void> updateStart() =>
      updateStatus(!_ref.read(runTimeProvider.notifier).isStart);

  void updateCurrentUnfoldSet(Set<String> value) {
    final currentProfile = _ref.read(currentProfileProvider);
    if (currentProfile == null) {
      return;
    }
    _ref.read(profilesProvider.notifier).setProfile(
          currentProfile.copyWith(
            unfoldSet: value,
          ),
        );
  }

  Future<void> changeTileMode(Mode mode) async {
    if (!_ref.read(initProvider)) {
      globalState.pendingTileMode = mode;
      return;
    }
    await changeMode(mode);
    if (context.mounted) {
      await tile?.updateMode(_ref.read(patchClashConfigProvider).mode.name);
    }
  }

  Future<String?> _chooseGlobalLocation() async {
    await updateGroups();
    if (!context.mounted) return null;
    final global = _ref.read(groupsProvider).getGroup(GroupName.GLOBAL.name);
    final options = global?.all.where((p) => p.name != 'REJECT').toList();
    if (options == null || options.isEmpty) {
      globalState.showNotifier(appLocalizations.routingModeFailed);
      return null;
    }
    return globalState.showCommonDialog<String>(
      child: Builder(
          builder: (context) => CommonDialog(
                title: appLocalizations.chooseGlobalLocation,
                overrideScroll: true,
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(appLocalizations.cancel)),
                ],
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final name = options[index].name;
                    return ListTile(
                      title: EmojiText(
                          name == 'DIRECT'
                              ? '${appLocalizations.direct} (DIRECT)'
                              : name,
                          style: Theme.of(context).textTheme.bodyLarge),
                      onTap: () => Navigator.pop(context, name),
                    );
                  },
                ),
              )),
    );
  }

  int _modeIntent = 0;

  Future<void> changeMode(Mode mode) async {
    final profile = _ref.read(currentProfileIdProvider);
    final intent = ++_modeIntent;
    bool current() =>
        context.mounted &&
        intent == _modeIntent &&
        _ref.read(currentProfileIdProvider) == profile;
    if (mode == Mode.global && !_ref.read(globalModeEnabledProvider)) return;
    if (profile == null) {
      if (mode == Mode.rule) {
        _ref
            .read(patchClashConfigProvider.notifier)
            .updateState((state) => state.copyWith(mode: mode));
      }
      return;
    }
    var choose = false;
    try {
      await _queueConfigSetup(() async {
        if (!current()) return;
        final request = <String, Object?>{
          'profile-id': profile,
          'routing-mode': mode.name,
          'close-connections':
              _ref.read(effectiveAppSettingProvider).closeConnections,
        };
        final result = await clashCore.proxySwitch(request);
        // A lost response is ambiguous. Read back the mode without replaying
        // the mutation or closing another batch of connections.
        final reply =
            result ?? await clashCore.proxySwitch({...request, 'query': true});
        if (!context.mounted ||
            _ref.read(currentProfileIdProvider) != profile) {
          return;
        }
        if (reply?.status == 'choose') {
          _promptedGlobalProfile = profile;
          choose = true;
          return;
        }
        if (reply == null ||
            (!reply.accepted && reply.status != 'state') ||
            reply.routingMode != mode.name) {
          if (current()) {
            globalState.showNotifier(appLocalizations.routingModeFailed);
          }
          return;
        }
        _ref
            .read(patchClashConfigProvider.notifier)
            .updateState((state) => state.copyWith(mode: mode));
        if (mode == Mode.global) updateCurrentGroupName(GroupName.GLOBAL.name);
        if (reply.closeFailed > 0) {
          globalState.showNotifier(appLocalizations.routingModeCloseFailed);
        }
        addCheckIpNumDebounce();
        final lib = clashLib;
        if (lib != null && reply.snapshotKey.isNotEmpty) {
          await _queueColdStartWrite(() async {
            if (!await lib.saveRoutingMode(
                profile, reply.snapshotKey, mode.name)) {
              commonPrint.log('Could not save mode for autonomous start');
            }
          });
        }
        await updateGroups();
      });
      // Never hold the profile publication queue while waiting for input.
      if (!choose || !current()) return;
      final selected = await _chooseGlobalLocation();
      if (selected == null || !current()) return;
      await changeProxy(GroupName.GLOBAL.name, selected);
      if (current() &&
          getSelectedProxyName(GroupName.GLOBAL.name) == selected) {
        await changeMode(mode);
      }
    } catch (error) {
      commonPrint.log('Mode switch failed: ${diagnosticError(error)}');
      if (current()) {
        globalState.showNotifier(appLocalizations.routingModeFailed);
      }
    }
  }

  void updateAutoLaunch() {
    if (_ref.read(settingManagedProvider(SubscriptionSetting.autoLaunch))) {
      return;
    }
    _ref.read(appSettingProvider.notifier).updateState(
          (state) => state.copyWith(
            autoLaunch: !state.autoLaunch,
          ),
        );
  }

  void updateTheme(ThemeProps themeProps) {
    _ref.read(themeSettingProvider.notifier).updateState((_) => themeProps);
  }

  Future<void> updateVisible() async {
    final visible = await window?.isVisible;
    if (visible != null && !visible) {
      unawaited(window?.show(source: 'visibility toggle'));
    } else {
      window?.hide();
    }
  }

  void updateMode() {
    final modes = Mode.values
        .where((mode) =>
            mode != Mode.global || _ref.read(globalModeEnabledProvider))
        .toList();
    final index = modes.indexOf(_ref.read(patchClashConfigProvider).mode);
    unawaited(changeMode(modes[(index + 1) % modes.length]));
  }

  Future<void> handleAddOrUpdate(WidgetRef ref, [Rule? rule]) async {
    final res = await globalState.showCommonDialog<Rule>(
      child: AddRuleDialog(
        rule: rule,
        snippet: ref.read(
          profileOverrideStateProvider.select(
            (state) => state.snippet!,
          ),
        ),
      ),
    );
    if (res == null) {
      return;
    }
    ref.read(profileOverrideStateProvider.notifier).updateState(
      (state) {
        final model = state.copyWith.overrideData!(
          rule: state.overrideData!.rule.updateRules(
            (rules) {
              final index = rules.indexWhere((item) => item.id == res.id);
              if (index == -1) {
                return List.from([res, ...rules]);
              }
              return List.from(rules)..[index] = res;
            },
          ),
        );
        return model;
      },
    );
  }

  Future<bool> exportLogs() async {
    final logsRaw = _ref.read(logsProvider).list.map(
          (item) => item.toString(),
        );
    final data = await Isolate.run<List<int>>(() async {
      final logsRawString = logsRaw.join("\n");
      return utf8.encode(logsRawString);
    });
    return await picker.saveFile(
          utils.logFile,
          Uint8List.fromList(data),
        ) !=
        null;
  }

  Future<List<int>> backupData() async {
    final homeDirPath = await appPath.homeDirPath;
    final profilesPath = await appPath.profilesPath;
    final configJson = globalState.config.toJson();
    return Isolate.run<List<int>>(() async {
      final archive = Archive();
      archive.addJson("config.json", configJson);
      archive.addDirectoryToArchive(profilesPath, homeDirPath);
      final zipEncoder = ZipEncoder();
      return zipEncoder.encode(archive);
    });
  }

  Future<void> updateTray() async {
    await tray.update(
      trayState: _ref.read(trayStateProvider),
    );
  }

  Future<void> recoveryData(
    List<int> data,
    RecoveryOption recoveryOption,
  ) async {
    final archive = await Isolate.run<Archive>(() {
      final zipDecoder = ZipDecoder();
      return zipDecoder.decodeBytes(data);
    });
    final homeDirPath = await appPath.homeDirPath;
    final configs =
        archive.files.where((item) => item.name.endsWith(".json")).toList();
    final profiles =
        archive.files.where((item) => !item.name.endsWith(".json"));
    final configIndex =
        configs.indexWhere((config) => config.name == "config.json");
    if (configIndex == -1) throw "invalid backup file";
    final configFile = configs[configIndex];
    var tempConfig = Config.compatibleFromJson(
      json.decode(
        utf8.decode(configFile.content),
      ),
    );
    for (final profile in profiles) {
      if (!profile.isFile) continue;
      final filePath = join(homeDirPath, profile.name);
      final file = File(filePath);
      await file.create(recursive: true);
      await file.writeAsBytes(profile.content);
    }
    final clashConfigIndex =
        configs.indexWhere((config) => config.name == "clashConfig.json");
    if (clashConfigIndex != -1) {
      final clashConfigFile = configs[clashConfigIndex];
      tempConfig = tempConfig.copyWith(
        patchClashConfig: ClashConfig.fromJson(
          json.decode(
            utf8.decode(
              clashConfigFile.content,
            ),
          ),
        ),
      );
    }
    _recovery(
      tempConfig,
      recoveryOption,
    );
  }

  void _recovery(Config config, RecoveryOption recoveryOption) {
    final recoveryStrategy = _ref.read(appSettingProvider.select(
      (state) => state.recoveryStrategy,
    ));
    final profiles = config.profiles;
    if (recoveryStrategy == RecoveryStrategy.override) {
      _ref.read(profilesProvider.notifier).value = profiles;
    } else {
      for (final profile in profiles) {
        _ref.read(profilesProvider.notifier).setProfile(
              profile,
            );
      }
    }
    final onlyProfiles = recoveryOption == RecoveryOption.onlyProfiles;
    if (!onlyProfiles) {
      _ref.read(patchClashConfigProvider.notifier).value =
          config.patchClashConfig;
      _ref.read(appSettingProvider.notifier).value = config.appSetting;
      _ref.read(currentProfileIdProvider.notifier).value =
          config.currentProfileId;
      _ref.read(appDAVSettingProvider.notifier).value = config.dav;
      _ref.read(themeSettingProvider.notifier).value = config.themeProps;
      _ref.read(windowSettingProvider.notifier).value = config.windowProps;
      _ref.read(vpnSettingProvider.notifier).value = config.vpnProps;
      _ref.read(proxiesStyleSettingProvider.notifier).value =
          config.proxiesStyle;
      _ref.read(overrideDnsProvider.notifier).value = config.overrideDns;
      _ref.read(networkSettingProvider.notifier).value = config.networkProps;
      _ref.read(hotKeyActionsProvider.notifier).value = config.hotKeyActions;
      _ref.read(scriptStateProvider.notifier).value = config.scriptProps;
    }
    final currentProfile = _ref.read(currentProfileProvider);
    if (currentProfile == null) {
      _ref.read(currentProfileIdProvider.notifier).value = profiles.first.id;
    }
    savePreferencesDebounce();
  }
}
