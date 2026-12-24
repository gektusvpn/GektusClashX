// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class AppLocalizations {
  AppLocalizations();

  static AppLocalizations? _current;

  static AppLocalizations get current {
    assert(
      _current != null,
      'No instance of AppLocalizations was loaded. Try to initialize the AppLocalizations delegate before accessing AppLocalizations.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<AppLocalizations> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = AppLocalizations();
      AppLocalizations._current = instance;

      return instance;
    });
  }

  static AppLocalizations of(BuildContext context) {
    final instance = AppLocalizations.maybeOf(context);
    assert(
      instance != null,
      'No instance of AppLocalizations present in the widget tree. Did you add AppLocalizations.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static AppLocalizations? maybeOf(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  /// `Notifications`
  String get notifyCenter {
    return Intl.message(
      'Notifications',
      name: 'notifyCenter',
      desc: '',
      args: [],
    );
  }

  /// `Nothing new yet`
  String get notifyEmpty {
    return Intl.message(
      'Nothing new yet',
      name: 'notifyEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Service news, important messages and updates will appear here.`
  String get notifyHint {
    return Intl.message(
      'Service news, important messages and updates will appear here.',
      name: 'notifyHint',
      desc: '',
      args: [],
    );
  }

  /// `Mark all as read`
  String get notifyReadAll {
    return Intl.message(
      'Mark all as read',
      name: 'notifyReadAll',
      desc: '',
      args: [],
    );
  }

  /// `Read`
  String get notifyRead {
    return Intl.message('Read', name: 'notifyRead', desc: '', args: []);
  }

  /// `Unread`
  String get notifyUnread {
    return Intl.message('Unread', name: 'notifyUnread', desc: '', args: []);
  }

  /// `Hide`
  String get notifyHide {
    return Intl.message('Hide', name: 'notifyHide', desc: '', args: []);
  }

  /// `Receive notifications`
  String get notifyEnabled {
    return Intl.message(
      'Receive notifications',
      name: 'notifyEnabled',
      desc: '',
      args: [],
    );
  }

  /// `System notifications`
  String get notifySystem {
    return Intl.message(
      'System notifications',
      name: 'notifySystem',
      desc: '',
      args: [],
    );
  }

  /// `Check in the background when VPN is off`
  String get notifyBackground {
    return Intl.message(
      'Check in the background when VPN is off',
      name: 'notifyBackground',
      desc: '',
      args: [],
    );
  }

  /// `Service news`
  String get notifyNews {
    return Intl.message('Service news', name: 'notifyNews', desc: '', args: []);
  }

  /// `Maintenance and warnings`
  String get notifyMaintenance {
    return Intl.message(
      'Maintenance and warnings',
      name: 'notifyMaintenance',
      desc: '',
      args: [],
    );
  }

  /// `App updates`
  String get notifyUpdates {
    return Intl.message(
      'App updates',
      name: 'notifyUpdates',
      desc: '',
      args: [],
    );
  }

  /// `Offers and promotions`
  String get notifyPromo {
    return Intl.message(
      'Offers and promotions',
      name: 'notifyPromo',
      desc: '',
      args: [],
    );
  }

  /// `Home banners`
  String get notifyBanners {
    return Intl.message(
      'Home banners',
      name: 'notifyBanners',
      desc: '',
      args: [],
    );
  }

  /// `Check now`
  String get notifyCheck {
    return Intl.message('Check now', name: 'notifyCheck', desc: '', args: []);
  }

  /// `Last successful check`
  String get notifyLast {
    return Intl.message(
      'Last successful check',
      name: 'notifyLast',
      desc: '',
      args: [],
    );
  }

  /// `Android notification settings`
  String get notifyPermission {
    return Intl.message(
      'Android notification settings',
      name: 'notifyPermission',
      desc: '',
      args: [],
    );
  }

  /// `Notifications are blocked by Android`
  String get notifyDenied {
    return Intl.message(
      'Notifications are blocked by Android',
      name: 'notifyDenied',
      desc: '',
      args: [],
    );
  }

  /// `Categories`
  String get notifyTypes {
    return Intl.message('Categories', name: 'notifyTypes', desc: '', args: []);
  }

  /// `Updates`
  String get aboutUpdates {
    return Intl.message('Updates', name: 'aboutUpdates', desc: '', args: []);
  }

  /// `Links`
  String get aboutLinks {
    return Intl.message('Links', name: 'aboutLinks', desc: '', args: []);
  }

  /// `Update channel`
  String get updateChannel {
    return Intl.message(
      'Update channel',
      name: 'updateChannel',
      desc: '',
      args: [],
    );
  }

  /// `Stable`
  String get updateChannelStable {
    return Intl.message(
      'Stable',
      name: 'updateChannelStable',
      desc: '',
      args: [],
    );
  }

  /// `Testing`
  String get updateChannelTesting {
    return Intl.message(
      'Testing',
      name: 'updateChannelTesting',
      desc: '',
      args: [],
    );
  }

  /// `No downgrades.`
  String get updateChannelStableDescription {
    return Intl.message(
      'No downgrades.',
      name: 'updateChannelStableDescription',
      desc: '',
      args: [],
    );
  }

  /// `Preview new features in early builds that may contain bugs.`
  String get updateChannelDescription {
    return Intl.message(
      'Preview new features in early builds that may contain bugs.',
      name: 'updateChannelDescription',
      desc: '',
      args: [],
    );
  }

  /// `Update the app`
  String get coreCompatibilityTitle {
    return Intl.message(
      'Update the app',
      name: 'coreCompatibilityTitle',
      desc: '',
      args: [],
    );
  }

  /// `Update the app to get a new configuration from your subscription.`
  String get coreCompatibilityMessage {
    return Intl.message(
      'Update the app to get a new configuration from your subscription.',
      name: 'coreCompatibilityMessage',
      desc: '',
      args: [],
    );
  }

  /// `Could not check subscription compatibility. Please try again.`
  String get coreCompatibilityUnknown {
    return Intl.message(
      'Could not check subscription compatibility. Please try again.',
      name: 'coreCompatibilityUnknown',
      desc: '',
      args: [],
    );
  }

  /// `Device limit reached`
  String get hwidDeviceLimitTitle {
    return Intl.message(
      'Device limit reached',
      name: 'hwidDeviceLimitTitle',
      desc: '',
      args: [],
    );
  }

  /// `This subscription has reached its device limit. Remove an unused device in your account or contact support.`
  String get hwidDeviceLimitMessage {
    return Intl.message(
      'This subscription has reached its device limit. Remove an unused device in your account or contact support.',
      name: 'hwidDeviceLimitMessage',
      desc: '',
      args: [],
    );
  }

  /// `News`
  String get news {
    return Intl.message('News', name: 'news', desc: '', args: []);
  }

  /// `All news`
  String get allNews {
    return Intl.message('All news', name: 'allNews', desc: '', args: []);
  }

  /// `Post`
  String get newsPost {
    return Intl.message('Post', name: 'newsPost', desc: '', args: []);
  }

  /// `Read more`
  String get readNews {
    return Intl.message('Read more', name: 'readNews', desc: '', args: []);
  }

  /// `Subscribe`
  String get newsSubscribe {
    return Intl.message('Subscribe', name: 'newsSubscribe', desc: '', args: []);
  }

  /// `Open feed`
  String get newsOpenFeed {
    return Intl.message('Open feed', name: 'newsOpenFeed', desc: '', args: []);
  }

  /// `Open original`
  String get newsSource {
    return Intl.message(
      'Open original',
      name: 'newsSource',
      desc: '',
      args: [],
    );
  }

  /// `No posts yet`
  String get newsEmpty {
    return Intl.message('No posts yet', name: 'newsEmpty', desc: '', args: []);
  }

  /// `Could not load the news. Please try again later.`
  String get newsLoadFailed {
    return Intl.message(
      'Could not load the news. Please try again later.',
      name: 'newsLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Loading news`
  String get newsLoading {
    return Intl.message(
      'Loading news',
      name: 'newsLoading',
      desc: '',
      args: [],
    );
  }

  /// `Showing saved news. The feed is temporarily unavailable.`
  String get newsCached {
    return Intl.message(
      'Showing saved news. The feed is temporarily unavailable.',
      name: 'newsCached',
      desc: '',
      args: [],
    );
  }

  /// `Update available`
  String get appUpdatePromptTitle {
    return Intl.message(
      'Update available',
      name: 'appUpdatePromptTitle',
      desc: '',
      args: [],
    );
  }

  /// `You can keep using the app while the update downloads.`
  String get appUpdatePromptDescription {
    return Intl.message(
      'You can keep using the app while the update downloads.',
      name: 'appUpdatePromptDescription',
      desc: '',
      args: [],
    );
  }

  /// `Your browser will open the download for the new version.`
  String get appUpdatePromptDesktopDescription {
    return Intl.message(
      'Your browser will open the download for the new version.',
      name: 'appUpdatePromptDesktopDescription',
      desc: '',
      args: [],
    );
  }

  /// `Later`
  String get appUpdateLater {
    return Intl.message('Later', name: 'appUpdateLater', desc: '', args: []);
  }

  /// `New version`
  String get appUpdateNewVersion {
    return Intl.message(
      'New version',
      name: 'appUpdateNewVersion',
      desc: '',
      args: [],
    );
  }

  /// `Include in VPN`
  String get includeInVpn {
    return Intl.message(
      'Include in VPN',
      name: 'includeInVpn',
      desc: '',
      args: [],
    );
  }

  /// `Exclude from VPN`
  String get excludeFromVpn {
    return Intl.message(
      'Exclude from VPN',
      name: 'excludeFromVpn',
      desc: '',
      args: [],
    );
  }

  /// `Only the selected apps are routed through the VPN; all others connect directly.`
  String get whitelistModeDesc {
    return Intl.message(
      'Only the selected apps are routed through the VPN; all others connect directly.',
      name: 'whitelistModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `The selected apps connect directly; all others are routed through the VPN.`
  String get blacklistModeDesc {
    return Intl.message(
      'The selected apps connect directly; all others are routed through the VPN.',
      name: 'blacklistModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Go to selected`
  String get goToSelected {
    return Intl.message(
      'Go to selected',
      name: 'goToSelected',
      desc: '',
      args: [],
    );
  }

  /// `Test all groups`
  String get testAllDelay {
    return Intl.message(
      'Test all groups',
      name: 'testAllDelay',
      desc: '',
      args: [],
    );
  }

  /// `Collapse all`
  String get collapseAll {
    return Intl.message(
      'Collapse all',
      name: 'collapseAll',
      desc: '',
      args: [],
    );
  }

  /// `Expand all`
  String get expandAll {
    return Intl.message('Expand all', name: 'expandAll', desc: '', args: []);
  }

  /// `HWID binding is not supported on this platform.`
  String get hwidNotSupported {
    return Intl.message(
      'HWID binding is not supported on this platform.',
      name: 'hwidNotSupported',
      desc: '',
      args: [],
    );
  }

  /// `Runtime config`
  String get runtimeConfig {
    return Intl.message(
      'Runtime config',
      name: 'runtimeConfig',
      desc: '',
      args: [],
    );
  }

  /// `Runtime config not available`
  String get runtimeConfigNotAvailable {
    return Intl.message(
      'Runtime config not available',
      name: 'runtimeConfigNotAvailable',
      desc: '',
      args: [],
    );
  }

  /// `Core update`
  String get coreUpdate {
    return Intl.message('Core update', name: 'coreUpdate', desc: '', args: []);
  }

  /// `Checking for updates...`
  String get coreUpdateChecking {
    return Intl.message(
      'Checking for updates...',
      name: 'coreUpdateChecking',
      desc: '',
      args: [],
    );
  }

  /// `Downloading...`
  String get coreUpdateDownloading {
    return Intl.message(
      'Downloading...',
      name: 'coreUpdateDownloading',
      desc: '',
      args: [],
    );
  }

  /// `Core update available`
  String get coreUpdateAvailable {
    return Intl.message(
      'Core update available',
      name: 'coreUpdateAvailable',
      desc: '',
      args: [],
    );
  }

  /// `Core updated successfully`
  String get coreUpdateSuccess {
    return Intl.message(
      'Core updated successfully',
      name: 'coreUpdateSuccess',
      desc: '',
      args: [],
    );
  }

  /// `No core build is available for this platform.`
  String get coreUpdateAssetNotFound {
    return Intl.message(
      'No core build is available for this platform.',
      name: 'coreUpdateAssetNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Update failed`
  String get coreUpdateFailed {
    return Intl.message(
      'Update failed',
      name: 'coreUpdateFailed',
      desc: '',
      args: [],
    );
  }

  /// `Running`
  String get coreStatusRunning {
    return Intl.message(
      'Running',
      name: 'coreStatusRunning',
      desc: '',
      args: [],
    );
  }

  /// `Restarting`
  String get coreStatusRestarting {
    return Intl.message(
      'Restarting',
      name: 'coreStatusRestarting',
      desc: '',
      args: [],
    );
  }

  /// `Stopped`
  String get coreStatusStopped {
    return Intl.message(
      'Stopped',
      name: 'coreStatusStopped',
      desc: '',
      args: [],
    );
  }

  /// `Restart core`
  String get restartCore {
    return Intl.message(
      'Restart core',
      name: 'restartCore',
      desc: '',
      args: [],
    );
  }

  /// `By rule`
  String get rule {
    return Intl.message('By rule', name: 'rule', desc: '', args: []);
  }

  /// `Global`
  String get global {
    return Intl.message('Global', name: 'global', desc: '', args: []);
  }

  /// `Direct`
  String get direct {
    return Intl.message('Direct', name: 'direct', desc: '', args: []);
  }

  /// `Dashboard`
  String get dashboard {
    return Intl.message('Dashboard', name: 'dashboard', desc: '', args: []);
  }

  /// `Proxies`
  String get proxies {
    return Intl.message('Proxies', name: 'proxies', desc: '', args: []);
  }

  /// `Profile`
  String get profile {
    return Intl.message('Profile', name: 'profile', desc: '', args: []);
  }

  /// `Profiles`
  String get profiles {
    return Intl.message('Profiles', name: 'profiles', desc: '', args: []);
  }

  /// `Settings`
  String get tools {
    return Intl.message('Settings', name: 'tools', desc: '', args: []);
  }

  /// `Logs`
  String get logs {
    return Intl.message('Logs', name: 'logs', desc: '', args: []);
  }

  /// `Log capture records`
  String get logsDesc {
    return Intl.message(
      'Log capture records',
      name: 'logsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Resources`
  String get resources {
    return Intl.message('Resources', name: 'resources', desc: '', args: []);
  }

  /// `Manage external resources`
  String get resourcesDesc {
    return Intl.message(
      'Manage external resources',
      name: 'resourcesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Update All Geo Files`
  String get updateAllGeoData {
    return Intl.message(
      'Update All Geo Files',
      name: 'updateAllGeoData',
      desc: '',
      args: [],
    );
  }

  /// `Traffic usage`
  String get trafficUsage {
    return Intl.message(
      'Traffic usage',
      name: 'trafficUsage',
      desc: '',
      args: [],
    );
  }

  /// `Core info`
  String get coreInfo {
    return Intl.message('Core info', name: 'coreInfo', desc: '', args: []);
  }

  /// `Network speed`
  String get networkSpeed {
    return Intl.message(
      'Network speed',
      name: 'networkSpeed',
      desc: '',
      args: [],
    );
  }

  /// `Outbound mode`
  String get outboundMode {
    return Intl.message(
      'Outbound mode',
      name: 'outboundMode',
      desc: '',
      args: [],
    );
  }

  /// `Your IP Address`
  String get networkDetection {
    return Intl.message(
      'Your IP Address',
      name: 'networkDetection',
      desc: '',
      args: [],
    );
  }

  /// `Upload`
  String get upload {
    return Intl.message('Upload', name: 'upload', desc: '', args: []);
  }

  /// `Download`
  String get download {
    return Intl.message('Download', name: 'download', desc: '', args: []);
  }

  /// `No proxy`
  String get noProxy {
    return Intl.message('No proxy', name: 'noProxy', desc: '', args: []);
  }

  /// `Please create a profile or add a valid profile`
  String get noProxyDesc {
    return Intl.message(
      'Please create a profile or add a valid profile',
      name: 'noProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `No profile, Please add a profile`
  String get nullProfileDesc {
    return Intl.message(
      'No profile, Please add a profile',
      name: 'nullProfileDesc',
      desc: '',
      args: [],
    );
  }

  /// `Settings`
  String get settings {
    return Intl.message('Settings', name: 'settings', desc: '', args: []);
  }

  /// `Language`
  String get language {
    return Intl.message('Language', name: 'language', desc: '', args: []);
  }

  /// `Default`
  String get defaultText {
    return Intl.message('Default', name: 'defaultText', desc: '', args: []);
  }

  /// `More`
  String get more {
    return Intl.message('More', name: 'more', desc: '', args: []);
  }

  /// `Other`
  String get other {
    return Intl.message('Other', name: 'other', desc: '', args: []);
  }

  /// `About`
  String get about {
    return Intl.message('About', name: 'about', desc: '', args: []);
  }

  /// `English`
  String get en {
    return Intl.message('English', name: 'en', desc: '', args: []);
  }

  /// `Japanese`
  String get ja {
    return Intl.message('Japanese', name: 'ja', desc: '', args: []);
  }

  /// `Russian`
  String get ru {
    return Intl.message('Russian', name: 'ru', desc: '', args: []);
  }

  /// `Simplified Chinese`
  String get zh_CN {
    return Intl.message(
      'Simplified Chinese',
      name: 'zh_CN',
      desc: '',
      args: [],
    );
  }

  /// `Theme`
  String get theme {
    return Intl.message('Theme', name: 'theme', desc: '', args: []);
  }

  /// `Set dark mode and adjust colors`
  String get themeDesc {
    return Intl.message(
      'Set dark mode and adjust colors',
      name: 'themeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Override`
  String get override {
    return Intl.message('Override', name: 'override', desc: '', args: []);
  }

  /// `Override Proxy related config`
  String get overrideDesc {
    return Intl.message(
      'Override Proxy related config',
      name: 'overrideDesc',
      desc: '',
      args: [],
    );
  }

  /// `AllowLan`
  String get allowLan {
    return Intl.message('AllowLan', name: 'allowLan', desc: '', args: []);
  }

  /// `Allow access proxy through the LAN`
  String get allowLanDesc {
    return Intl.message(
      'Allow access proxy through the LAN',
      name: 'allowLanDesc',
      desc: '',
      args: [],
    );
  }

  /// `TUN`
  String get tun {
    return Intl.message('TUN', name: 'tun', desc: '', args: []);
  }

  /// `only effective in administrator mode`
  String get tunDesc {
    return Intl.message(
      'only effective in administrator mode',
      name: 'tunDesc',
      desc: '',
      args: [],
    );
  }

  /// `Minimize on exit`
  String get minimizeOnExit {
    return Intl.message(
      'Minimize on exit',
      name: 'minimizeOnExit',
      desc: '',
      args: [],
    );
  }

  /// `Modify the default system exit event`
  String get minimizeOnExitDesc {
    return Intl.message(
      'Modify the default system exit event',
      name: 'minimizeOnExitDesc',
      desc: '',
      args: [],
    );
  }

  /// `Auto launch`
  String get autoLaunch {
    return Intl.message('Auto launch', name: 'autoLaunch', desc: '', args: []);
  }

  /// `Follow the system self startup`
  String get autoLaunchDesc {
    return Intl.message(
      'Follow the system self startup',
      name: 'autoLaunchDesc',
      desc: '',
      args: [],
    );
  }

  /// `SilentLaunch`
  String get silentLaunch {
    return Intl.message(
      'SilentLaunch',
      name: 'silentLaunch',
      desc: '',
      args: [],
    );
  }

  /// `Start in the background`
  String get silentLaunchDesc {
    return Intl.message(
      'Start in the background',
      name: 'silentLaunchDesc',
      desc: '',
      args: [],
    );
  }

  /// `AutoRun`
  String get autoRun {
    return Intl.message('AutoRun', name: 'autoRun', desc: '', args: []);
  }

  /// `Auto run when the application is opened`
  String get autoRunDesc {
    return Intl.message(
      'Auto run when the application is opened',
      name: 'autoRunDesc',
      desc: '',
      args: [],
    );
  }

  /// `Override`
  String get overrideProviderSettings {
    return Intl.message(
      'Override',
      name: 'overrideProviderSettings',
      desc: '',
      args: [],
    );
  }

  /// `Ignore VPN provider settings and manage manually`
  String get overrideProviderSettingsDesc {
    return Intl.message(
      'Ignore VPN provider settings and manage manually',
      name: 'overrideProviderSettingsDesc',
      desc: '',
      args: [],
    );
  }

  /// `These settings are managed by your VPN provider`
  String get managedByProvider {
    return Intl.message(
      'These settings are managed by your VPN provider',
      name: 'managedByProvider',
      desc: '',
      args: [],
    );
  }

  /// `Override network settings`
  String get overrideNetworkSettings {
    return Intl.message(
      'Override network settings',
      name: 'overrideNetworkSettings',
      desc: '',
      args: [],
    );
  }

  /// `Ignore network settings from your VPN provider`
  String get overrideNetworkSettingsDesc {
    return Intl.message(
      'Ignore network settings from your VPN provider',
      name: 'overrideNetworkSettingsDesc',
      desc: '',
      args: [],
    );
  }

  /// `These parameters are managed by your VPN provider`
  String get managedByProviderNetwork {
    return Intl.message(
      'These parameters are managed by your VPN provider',
      name: 'managedByProviderNetwork',
      desc: '',
      args: [],
    );
  }

  /// `Logcat`
  String get logcat {
    return Intl.message('Logcat', name: 'logcat', desc: '', args: []);
  }

  /// `Disabling will hide the log entry`
  String get logcatDesc {
    return Intl.message(
      'Disabling will hide the log entry',
      name: 'logcatDesc',
      desc: '',
      args: [],
    );
  }

  /// `Auto check updates`
  String get autoCheckUpdate {
    return Intl.message(
      'Auto check updates',
      name: 'autoCheckUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Auto check for updates when the app starts`
  String get autoCheckUpdateDesc {
    return Intl.message(
      'Auto check for updates when the app starts',
      name: 'autoCheckUpdateDesc',
      desc: '',
      args: [],
    );
  }

  /// `Access control`
  String get accessControl {
    return Intl.message(
      'Access control',
      name: 'accessControl',
      desc: '',
      args: [],
    );
  }

  /// `Choose which apps use the VPN`
  String get accessControlDesc {
    return Intl.message(
      'Choose which apps use the VPN',
      name: 'accessControlDesc',
      desc: '',
      args: [],
    );
  }

  /// `App settings`
  String get application {
    return Intl.message(
      'App settings',
      name: 'application',
      desc: '',
      args: [],
    );
  }

  /// `Startup, updates, and app behavior`
  String get applicationDesc {
    return Intl.message(
      'Startup, updates, and app behavior',
      name: 'applicationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Edit`
  String get edit {
    return Intl.message('Edit', name: 'edit', desc: '', args: []);
  }

  /// `Confirm`
  String get confirm {
    return Intl.message('Confirm', name: 'confirm', desc: '', args: []);
  }

  /// `Update`
  String get update {
    return Intl.message('Update', name: 'update', desc: '', args: []);
  }

  /// `Updating subscription`
  String get updatingSubscription {
    return Intl.message(
      'Updating subscription',
      name: 'updatingSubscription',
      desc: '',
      args: [],
    );
  }

  /// `Add`
  String get add {
    return Intl.message('Add', name: 'add', desc: '', args: []);
  }

  /// `Save`
  String get save {
    return Intl.message('Save', name: 'save', desc: '', args: []);
  }

  /// `Delete`
  String get delete {
    return Intl.message('Delete', name: 'delete', desc: '', args: []);
  }

  /// `Years`
  String get years {
    return Intl.message('Years', name: 'years', desc: '', args: []);
  }

  /// `Months`
  String get months {
    return Intl.message('Months', name: 'months', desc: '', args: []);
  }

  /// `Hours`
  String get hours {
    return Intl.message('Hours', name: 'hours', desc: '', args: []);
  }

  /// `day`
  String get day {
    return Intl.message('day', name: 'day', desc: '', args: []);
  }

  /// `{days}d {time}`
  String vpnConnectionTimeWithDays(int days, String time) {
    return Intl.message(
      '${days}d $time',
      name: 'vpnConnectionTimeWithDays',
      desc: '',
      args: [days, time],
    );
  }

  /// `days`
  String get days {
    return Intl.message('days', name: 'days', desc: '', args: []);
  }

  /// `days`
  String get daysGenitive {
    return Intl.message('days', name: 'daysGenitive', desc: '', args: []);
  }

  /// `hour`
  String get hour {
    return Intl.message('hour', name: 'hour', desc: '', args: []);
  }

  /// `hours`
  String get hoursPlural {
    return Intl.message('hours', name: 'hoursPlural', desc: '', args: []);
  }

  /// `hours`
  String get hoursGenitive {
    return Intl.message('hours', name: 'hoursGenitive', desc: '', args: []);
  }

  /// `Minutes`
  String get minutes {
    return Intl.message('Minutes', name: 'minutes', desc: '', args: []);
  }

  /// `Seconds`
  String get seconds {
    return Intl.message('Seconds', name: 'seconds', desc: '', args: []);
  }

  /// ` Ago`
  String get ago {
    return Intl.message(' Ago', name: 'ago', desc: '', args: []);
  }

  /// `Just`
  String get just {
    return Intl.message('Just', name: 'just', desc: '', args: []);
  }

  /// `QR code`
  String get qrcode {
    return Intl.message('QR code', name: 'qrcode', desc: '', args: []);
  }

  /// `Scan QR code to obtain profile`
  String get qrcodeDesc {
    return Intl.message(
      'Scan QR code to obtain profile',
      name: 'qrcodeDesc',
      desc: '',
      args: [],
    );
  }

  /// `URL`
  String get url {
    return Intl.message('URL', name: 'url', desc: '', args: []);
  }

  /// `Load a profile from a link`
  String get urlDesc {
    return Intl.message(
      'Load a profile from a link',
      name: 'urlDesc',
      desc: '',
      args: [],
    );
  }

  /// `Subscription link`
  String get subscriptionLinkLabel {
    return Intl.message(
      'Subscription link',
      name: 'subscriptionLinkLabel',
      desc: '',
      args: [],
    );
  }

  /// `Paste the subscription link from your VPN provider.`
  String get subscriptionLinkHint {
    return Intl.message(
      'Paste the subscription link from your VPN provider.',
      name: 'subscriptionLinkHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a valid link starting with https:// or http://.`
  String get subscriptionLinkInvalid {
    return Intl.message(
      'Enter a valid link starting with https:// or http://.',
      name: 'subscriptionLinkInvalid',
      desc: '',
      args: [],
    );
  }

  /// `File`
  String get file {
    return Intl.message('File', name: 'file', desc: '', args: []);
  }

  /// `Directly upload profile`
  String get fileDesc {
    return Intl.message(
      'Directly upload profile',
      name: 'fileDesc',
      desc: '',
      args: [],
    );
  }

  /// `File is too large`
  String get fileTooLarge {
    return Intl.message(
      'File is too large',
      name: 'fileTooLarge',
      desc: '',
      args: [],
    );
  }

  /// `Name`
  String get name {
    return Intl.message('Name', name: 'name', desc: '', args: []);
  }

  /// `Please input the profile name`
  String get profileNameNullValidationDesc {
    return Intl.message(
      'Please input the profile name',
      name: 'profileNameNullValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please input the profile URL`
  String get profileUrlNullValidationDesc {
    return Intl.message(
      'Please input the profile URL',
      name: 'profileUrlNullValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please input a valid profile URL`
  String get profileUrlInvalidValidationDesc {
    return Intl.message(
      'Please input a valid profile URL',
      name: 'profileUrlInvalidValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Auto update`
  String get autoUpdate {
    return Intl.message('Auto update', name: 'autoUpdate', desc: '', args: []);
  }

  /// `Auto update interval (minutes)`
  String get autoUpdateInterval {
    return Intl.message(
      'Auto update interval (minutes)',
      name: 'autoUpdateInterval',
      desc: '',
      args: [],
    );
  }

  /// `Please enter the auto update interval time`
  String get profileAutoUpdateIntervalNullValidationDesc {
    return Intl.message(
      'Please enter the auto update interval time',
      name: 'profileAutoUpdateIntervalNullValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please input a valid interval time format`
  String get profileAutoUpdateIntervalInvalidValidationDesc {
    return Intl.message(
      'Please input a valid interval time format',
      name: 'profileAutoUpdateIntervalInvalidValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Theme mode`
  String get themeMode {
    return Intl.message('Theme mode', name: 'themeMode', desc: '', args: []);
  }

  /// `Theme color`
  String get themeColor {
    return Intl.message('Theme color', name: 'themeColor', desc: '', args: []);
  }

  /// `Preview`
  String get preview {
    return Intl.message('Preview', name: 'preview', desc: '', args: []);
  }

  /// `Auto`
  String get auto {
    return Intl.message('Auto', name: 'auto', desc: '', args: []);
  }

  /// `Light`
  String get light {
    return Intl.message('Light', name: 'light', desc: '', args: []);
  }

  /// `Dark`
  String get dark {
    return Intl.message('Dark', name: 'dark', desc: '', args: []);
  }

  /// `Import from URL`
  String get importFromURL {
    return Intl.message(
      'Import from URL',
      name: 'importFromURL',
      desc: '',
      args: [],
    );
  }

  /// `Submit`
  String get submit {
    return Intl.message('Submit', name: 'submit', desc: '', args: []);
  }

  /// `Adding profile from`
  String get doYouWantToPass {
    return Intl.message(
      'Adding profile from',
      name: 'doYouWantToPass',
      desc: '',
      args: [],
    );
  }

  /// `Create`
  String get create {
    return Intl.message('Create', name: 'create', desc: '', args: []);
  }

  /// `Sort by default`
  String get defaultSort {
    return Intl.message(
      'Sort by default',
      name: 'defaultSort',
      desc: '',
      args: [],
    );
  }

  /// `Sort by delay`
  String get delaySort {
    return Intl.message('Sort by delay', name: 'delaySort', desc: '', args: []);
  }

  /// `Sort by name`
  String get nameSort {
    return Intl.message('Sort by name', name: 'nameSort', desc: '', args: []);
  }

  /// `Please upload file`
  String get pleaseUploadFile {
    return Intl.message(
      'Please upload file',
      name: 'pleaseUploadFile',
      desc: '',
      args: [],
    );
  }

  /// `Please upload a valid QR code`
  String get pleaseUploadValidQrcode {
    return Intl.message(
      'Please upload a valid QR code',
      name: 'pleaseUploadValidQrcode',
      desc: '',
      args: [],
    );
  }

  /// `Blacklist mode`
  String get blacklistMode {
    return Intl.message(
      'Blacklist mode',
      name: 'blacklistMode',
      desc: '',
      args: [],
    );
  }

  /// `Whitelist mode`
  String get whitelistMode {
    return Intl.message(
      'Whitelist mode',
      name: 'whitelistMode',
      desc: '',
      args: [],
    );
  }

  /// `Filter system app`
  String get filterSystemApp {
    return Intl.message(
      'Filter system app',
      name: 'filterSystemApp',
      desc: '',
      args: [],
    );
  }

  /// `Cancel filter system app`
  String get cancelFilterSystemApp {
    return Intl.message(
      'Cancel filter system app',
      name: 'cancelFilterSystemApp',
      desc: '',
      args: [],
    );
  }

  /// `Select all`
  String get selectAll {
    return Intl.message('Select all', name: 'selectAll', desc: '', args: []);
  }

  /// `Cancel select all`
  String get cancelSelectAll {
    return Intl.message(
      'Cancel select all',
      name: 'cancelSelectAll',
      desc: '',
      args: [],
    );
  }

  /// `App access control`
  String get appAccessControl {
    return Intl.message(
      'App access control',
      name: 'appAccessControl',
      desc: '',
      args: [],
    );
  }

  /// `Only allow selected app to enter VPN`
  String get accessControlAllowDesc {
    return Intl.message(
      'Only allow selected app to enter VPN',
      name: 'accessControlAllowDesc',
      desc: '',
      args: [],
    );
  }

  /// `The selected application will be excluded from VPN`
  String get accessControlNotAllowDesc {
    return Intl.message(
      'The selected application will be excluded from VPN',
      name: 'accessControlNotAllowDesc',
      desc: '',
      args: [],
    );
  }

  /// `Selected`
  String get selected {
    return Intl.message('Selected', name: 'selected', desc: '', args: []);
  }

  /// `unable to update current profile`
  String get unableToUpdateCurrentProfileDesc {
    return Intl.message(
      'unable to update current profile',
      name: 'unableToUpdateCurrentProfileDesc',
      desc: '',
      args: [],
    );
  }

  /// `No more info`
  String get noMoreInfoDesc {
    return Intl.message(
      'No more info',
      name: 'noMoreInfoDesc',
      desc: '',
      args: [],
    );
  }

  /// `profile parse error`
  String get profileParseErrorDesc {
    return Intl.message(
      'profile parse error',
      name: 'profileParseErrorDesc',
      desc: '',
      args: [],
    );
  }

  /// `ProxyPort`
  String get proxyPort {
    return Intl.message('ProxyPort', name: 'proxyPort', desc: '', args: []);
  }

  /// `Set the Clash listening port`
  String get proxyPortDesc {
    return Intl.message(
      'Set the Clash listening port',
      name: 'proxyPortDesc',
      desc: '',
      args: [],
    );
  }

  /// `Port`
  String get port {
    return Intl.message('Port', name: 'port', desc: '', args: []);
  }

  /// `LogLevel`
  String get logLevel {
    return Intl.message('LogLevel', name: 'logLevel', desc: '', args: []);
  }

  /// `Show`
  String get show {
    return Intl.message('Show', name: 'show', desc: '', args: []);
  }

  /// `Restart`
  String get restart {
    return Intl.message('Restart', name: 'restart', desc: '', args: []);
  }

  /// `Exit`
  String get exit {
    return Intl.message('Exit', name: 'exit', desc: '', args: []);
  }

  /// `System proxy`
  String get systemProxy {
    return Intl.message(
      'System proxy',
      name: 'systemProxy',
      desc: '',
      args: [],
    );
  }

  /// `Project`
  String get project {
    return Intl.message('Project', name: 'project', desc: '', args: []);
  }

  /// `Core`
  String get core {
    return Intl.message('Core', name: 'core', desc: '', args: []);
  }

  /// `Animations`
  String get motionTitle {
    return Intl.message('Animations', name: 'motionTitle', desc: '', args: []);
  }

  /// `Automatic`
  String get motionAutomatic {
    return Intl.message(
      'Automatic',
      name: 'motionAutomatic',
      desc: '',
      args: [],
    );
  }

  /// `Full`
  String get motionFull {
    return Intl.message('Full', name: 'motionFull', desc: '', args: []);
  }

  /// `Reduced`
  String get motionReduced {
    return Intl.message('Reduced', name: 'motionReduced', desc: '', args: []);
  }

  /// `Reduce motion on low-end devices and when frames frequently lag.`
  String get motionAutomaticDesc {
    return Intl.message(
      'Reduce motion on low-end devices and when frames frequently lag.',
      name: 'motionAutomaticDesc',
      desc: '',
      args: [],
    );
  }

  /// `Keep VPN running in the background`
  String get batteryPromptTitle {
    return Intl.message(
      'Keep VPN running in the background',
      name: 'batteryPromptTitle',
      desc: '',
      args: [],
    );
  }

  /// `Allow unrestricted battery use to help keep the VPN connected when the screen is locked. This may increase battery use.`
  String get batteryPromptBody {
    return Intl.message(
      'Allow unrestricted battery use to help keep the VPN connected when the screen is locked. This may increase battery use.',
      name: 'batteryPromptBody',
      desc: '',
      args: [],
    );
  }

  /// `Set up`
  String get batteryPromptSetup {
    return Intl.message(
      'Set up',
      name: 'batteryPromptSetup',
      desc: '',
      args: [],
    );
  }

  /// `Don’t remind me again`
  String get batteryPromptNever {
    return Intl.message(
      'Don’t remind me again',
      name: 'batteryPromptNever',
      desc: '',
      args: [],
    );
  }

  /// `Reduce motion`
  String get reduceMotion {
    return Intl.message(
      'Reduce motion',
      name: 'reduceMotion',
      desc: '',
      args: [],
    );
  }

  /// `An open-source proxy client built on Mihomo.`
  String get desc {
    return Intl.message(
      'An open-source proxy client built on Mihomo.',
      name: 'desc',
      desc: '',
      args: [],
    );
  }

  /// `Starting VPN...`
  String get startVpn {
    return Intl.message(
      'Starting VPN...',
      name: 'startVpn',
      desc: '',
      args: [],
    );
  }

  /// `Stopping VPN...`
  String get stopVpn {
    return Intl.message('Stopping VPN...', name: 'stopVpn', desc: '', args: []);
  }

  /// `Discovery a new version`
  String get discovery {
    return Intl.message(
      'Discovery a new version',
      name: 'discovery',
      desc: '',
      args: [],
    );
  }

  /// `Compatibility mode`
  String get compatible {
    return Intl.message(
      'Compatibility mode',
      name: 'compatible',
      desc: '',
      args: [],
    );
  }

  /// `Opening it will lose part of its application ability and gain the support of full amount of Clash.`
  String get compatibleDesc {
    return Intl.message(
      'Opening it will lose part of its application ability and gain the support of full amount of Clash.',
      name: 'compatibleDesc',
      desc: '',
      args: [],
    );
  }

  /// `The current proxy group cannot be selected.`
  String get notSelectedTip {
    return Intl.message(
      'The current proxy group cannot be selected.',
      name: 'notSelectedTip',
      desc: '',
      args: [],
    );
  }

  /// `tip`
  String get tip {
    return Intl.message('tip', name: 'tip', desc: '', args: []);
  }

  /// `Backup and Recovery`
  String get backupAndRecovery {
    return Intl.message(
      'Backup and Recovery',
      name: 'backupAndRecovery',
      desc: '',
      args: [],
    );
  }

  /// `Sync data via WebDAV or file`
  String get backupAndRecoveryDesc {
    return Intl.message(
      'Sync data via WebDAV or file',
      name: 'backupAndRecoveryDesc',
      desc: '',
      args: [],
    );
  }

  /// `Account`
  String get account {
    return Intl.message('Account', name: 'account', desc: '', args: []);
  }

  /// `Backup`
  String get backup {
    return Intl.message('Backup', name: 'backup', desc: '', args: []);
  }

  /// `Recovery`
  String get recovery {
    return Intl.message('Recovery', name: 'recovery', desc: '', args: []);
  }

  /// `Only recovery profiles`
  String get recoveryProfiles {
    return Intl.message(
      'Only recovery profiles',
      name: 'recoveryProfiles',
      desc: '',
      args: [],
    );
  }

  /// `Recovery all data`
  String get recoveryAll {
    return Intl.message(
      'Recovery all data',
      name: 'recoveryAll',
      desc: '',
      args: [],
    );
  }

  /// `Recovery success`
  String get recoverySuccess {
    return Intl.message(
      'Recovery success',
      name: 'recoverySuccess',
      desc: '',
      args: [],
    );
  }

  /// `Backup success`
  String get backupSuccess {
    return Intl.message(
      'Backup success',
      name: 'backupSuccess',
      desc: '',
      args: [],
    );
  }

  /// `No info`
  String get noInfo {
    return Intl.message('No info', name: 'noInfo', desc: '', args: []);
  }

  /// `Please bind WebDAV`
  String get pleaseBindWebDAV {
    return Intl.message(
      'Please bind WebDAV',
      name: 'pleaseBindWebDAV',
      desc: '',
      args: [],
    );
  }

  /// `Bind`
  String get bind {
    return Intl.message('Bind', name: 'bind', desc: '', args: []);
  }

  /// `Connectivity：`
  String get connectivity {
    return Intl.message(
      'Connectivity：',
      name: 'connectivity',
      desc: '',
      args: [],
    );
  }

  /// `WebDAV configuration`
  String get webDAVConfiguration {
    return Intl.message(
      'WebDAV configuration',
      name: 'webDAVConfiguration',
      desc: '',
      args: [],
    );
  }

  /// `Address`
  String get address {
    return Intl.message('Address', name: 'address', desc: '', args: []);
  }

  /// `WebDAV server address`
  String get addressHelp {
    return Intl.message(
      'WebDAV server address',
      name: 'addressHelp',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a valid WebDAV address`
  String get addressTip {
    return Intl.message(
      'Please enter a valid WebDAV address',
      name: 'addressTip',
      desc: '',
      args: [],
    );
  }

  /// `Password`
  String get password {
    return Intl.message('Password', name: 'password', desc: '', args: []);
  }

  /// `Check for updates`
  String get checkUpdate {
    return Intl.message(
      'Check for updates',
      name: 'checkUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Discover the new version`
  String get discoverNewVersion {
    return Intl.message(
      'Discover the new version',
      name: 'discoverNewVersion',
      desc: '',
      args: [],
    );
  }

  /// `No updates available`
  String get checkUpdateError {
    return Intl.message(
      'No updates available',
      name: 'checkUpdateError',
      desc: '',
      args: [],
    );
  }

  /// `Couldn’t check for updates. Try again.`
  String get appUpdateCheckFailed {
    return Intl.message(
      'Couldn’t check for updates. Try again.',
      name: 'appUpdateCheckFailed',
      desc: '',
      args: [],
    );
  }

  /// `Go to download`
  String get goDownload {
    return Intl.message(
      'Go to download',
      name: 'goDownload',
      desc: '',
      args: [],
    );
  }

  /// `Download update`
  String get downloadUpdate {
    return Intl.message(
      'Download update',
      name: 'downloadUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Downloading update…`
  String get downloadingAppUpdate {
    return Intl.message(
      'Downloading update…',
      name: 'downloadingAppUpdate',
      desc: '',
      args: [],
    );
  }

  /// `A new version is available:`
  String get appUpdateAvailable {
    return Intl.message(
      'A new version is available:',
      name: 'appUpdateAvailable',
      desc: '',
      args: [],
    );
  }

  /// `The update is ready to install.`
  String get appUpdateReady {
    return Intl.message(
      'The update is ready to install.',
      name: 'appUpdateReady',
      desc: '',
      args: [],
    );
  }

  /// `Install`
  String get install {
    return Intl.message('Install', name: 'install', desc: '', args: []);
  }

  /// `Could not start VPN`
  String get vpnStartFailed {
    return Intl.message(
      'Could not start VPN',
      name: 'vpnStartFailed',
      desc: '',
      args: [],
    );
  }

  /// `Could not open local port {port}. Check whether another app is using it.`
  String vpnStartPort(Object port) {
    return Intl.message(
      'Could not open local port $port. Check whether another app is using it.',
      name: 'vpnStartPort',
      desc: '',
      args: [port],
    );
  }

  /// `Could not start the TUN adapter. Check app permissions and TUN settings.`
  String get vpnStartTun {
    return Intl.message(
      'Could not start the TUN adapter. Check app permissions and TUN settings.',
      name: 'vpnStartTun',
      desc: '',
      args: [],
    );
  }

  /// `The core could not load the profile. Check your subscription and try again.`
  String get vpnStartConfig {
    return Intl.message(
      'The core could not load the profile. Check your subscription and try again.',
      name: 'vpnStartConfig',
      desc: '',
      args: [],
    );
  }

  /// `The core is not responding. Retrying will restart the core.`
  String get vpnStartUnavailable {
    return Intl.message(
      'The core is not responding. Retrying will restart the core.',
      name: 'vpnStartUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Retry`
  String get retry {
    return Intl.message('Retry', name: 'retry', desc: '', args: []);
  }

  /// `Share`
  String get share {
    return Intl.message('Share', name: 'share', desc: '', args: []);
  }

  /// `No APK for this device was found in the GitHub release.`
  String get appUpdateAssetNotFound {
    return Intl.message(
      'No APK for this device was found in the GitHub release.',
      name: 'appUpdateAssetNotFound',
      desc: '',
      args: [],
    );
  }

  /// `The update integrity could not be verified.`
  String get appUpdateVerificationFailed {
    return Intl.message(
      'The update integrity could not be verified.',
      name: 'appUpdateVerificationFailed',
      desc: '',
      args: [],
    );
  }

  /// `Download failed`
  String get appUpdateDownloadError {
    return Intl.message(
      'Download failed',
      name: 'appUpdateDownloadError',
      desc: '',
      args: [],
    );
  }

  /// `Installation failed`
  String get appUpdateInstallError {
    return Intl.message(
      'Installation failed',
      name: 'appUpdateInstallError',
      desc: '',
      args: [],
    );
  }

  /// `{error}. Show details`
  String appUpdateErrorDetails(Object error) {
    return Intl.message(
      '$error. Show details',
      name: 'appUpdateErrorDetails',
      desc: '',
      args: [error],
    );
  }

  /// `The update could not be downloaded.`
  String get appUpdateDownloadFailed {
    return Intl.message(
      'The update could not be downloaded.',
      name: 'appUpdateDownloadFailed',
      desc: '',
      args: [],
    );
  }

  /// `The update installer could not be opened.`
  String get appUpdateInstallFailed {
    return Intl.message(
      'The update installer could not be opened.',
      name: 'appUpdateInstallFailed',
      desc: '',
      args: [],
    );
  }

  /// `Permission to install apps from GektusClashX was not granted.`
  String get appUpdateInstallPermissionDenied {
    return Intl.message(
      'Permission to install apps from GektusClashX was not granted.',
      name: 'appUpdateInstallPermissionDenied',
      desc: '',
      args: [],
    );
  }

  /// `This update cannot be installed over the current build. Reinstall the app once; future updates will then install normally.`
  String get appUpdateInvalidPackage {
    return Intl.message(
      'This update cannot be installed over the current build. Reinstall the app once; future updates will then install normally.',
      name: 'appUpdateInvalidPackage',
      desc: '',
      args: [],
    );
  }

  /// `Unknown`
  String get unknown {
    return Intl.message('Unknown', name: 'unknown', desc: '', args: []);
  }

  /// `GeoData`
  String get geoData {
    return Intl.message('GeoData', name: 'geoData', desc: '', args: []);
  }

  /// `External resources`
  String get externalResources {
    return Intl.message(
      'External resources',
      name: 'externalResources',
      desc: '',
      args: [],
    );
  }

  /// `Checking...`
  String get checking {
    return Intl.message('Checking...', name: 'checking', desc: '', args: []);
  }

  /// `Determining IP...`
  String get determiningIp {
    return Intl.message(
      'Determining IP...',
      name: 'determiningIp',
      desc: '',
      args: [],
    );
  }

  /// `Locations`
  String get locations {
    return Intl.message('Locations', name: 'locations', desc: '', args: []);
  }

  /// `Country`
  String get country {
    return Intl.message('Country', name: 'country', desc: '', args: []);
  }

  /// `Check error`
  String get checkError {
    return Intl.message('Check error', name: 'checkError', desc: '', args: []);
  }

  /// `Search`
  String get search {
    return Intl.message('Search', name: 'search', desc: '', args: []);
  }

  /// `Allow applications to bypass VPN`
  String get allowBypass {
    return Intl.message(
      'Allow applications to bypass VPN',
      name: 'allowBypass',
      desc: '',
      args: [],
    );
  }

  /// `Some apps can bypass VPN when turned on`
  String get allowBypassDesc {
    return Intl.message(
      'Some apps can bypass VPN when turned on',
      name: 'allowBypassDesc',
      desc: '',
      args: [],
    );
  }

  /// `ExternalController`
  String get externalController {
    return Intl.message(
      'ExternalController',
      name: 'externalController',
      desc: '',
      args: [],
    );
  }

  /// `Once enabled, the Clash kernel can be controlled on port 9090`
  String get externalControllerDesc {
    return Intl.message(
      'Once enabled, the Clash kernel can be controlled on port 9090',
      name: 'externalControllerDesc',
      desc: '',
      args: [],
    );
  }

  /// `When turned on it will be able to receive IPv6 traffic`
  String get ipv6Desc {
    return Intl.message(
      'When turned on it will be able to receive IPv6 traffic',
      name: 'ipv6Desc',
      desc: '',
      args: [],
    );
  }

  /// `App`
  String get app {
    return Intl.message('App', name: 'app', desc: '', args: []);
  }

  /// `General`
  String get general {
    return Intl.message('General', name: 'general', desc: '', args: []);
  }

  /// `Attach HTTP proxy to VpnService`
  String get vpnSystemProxyDesc {
    return Intl.message(
      'Attach HTTP proxy to VpnService',
      name: 'vpnSystemProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Attach HTTP proxy to VpnService`
  String get systemProxyDesc {
    return Intl.message(
      'Attach HTTP proxy to VpnService',
      name: 'systemProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Unified delay`
  String get unifiedDelay {
    return Intl.message(
      'Unified delay',
      name: 'unifiedDelay',
      desc: '',
      args: [],
    );
  }

  /// `Remove extra delays such as handshaking`
  String get unifiedDelayDesc {
    return Intl.message(
      'Remove extra delays such as handshaking',
      name: 'unifiedDelayDesc',
      desc: '',
      args: [],
    );
  }

  /// `TCP concurrent`
  String get tcpConcurrent {
    return Intl.message(
      'TCP concurrent',
      name: 'tcpConcurrent',
      desc: '',
      args: [],
    );
  }

  /// `Enabling it will allow TCP concurrency`
  String get tcpConcurrentDesc {
    return Intl.message(
      'Enabling it will allow TCP concurrency',
      name: 'tcpConcurrentDesc',
      desc: '',
      args: [],
    );
  }

  /// `Geo Low Memory Mode`
  String get geodataLoader {
    return Intl.message(
      'Geo Low Memory Mode',
      name: 'geodataLoader',
      desc: '',
      args: [],
    );
  }

  /// `Enabling will use the Geo low memory loader`
  String get geodataLoaderDesc {
    return Intl.message(
      'Enabling will use the Geo low memory loader',
      name: 'geodataLoaderDesc',
      desc: '',
      args: [],
    );
  }

  /// `Requests`
  String get requests {
    return Intl.message('Requests', name: 'requests', desc: '', args: []);
  }

  /// `View recently request records`
  String get requestsDesc {
    return Intl.message(
      'View recently request records',
      name: 'requestsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Find process`
  String get findProcessMode {
    return Intl.message(
      'Find process',
      name: 'findProcessMode',
      desc: '',
      args: [],
    );
  }

  /// `Init`
  String get init {
    return Intl.message('Init', name: 'init', desc: '', args: []);
  }

  /// `Long term effective`
  String get infiniteTime {
    return Intl.message(
      'Long term effective',
      name: 'infiniteTime',
      desc: '',
      args: [],
    );
  }

  /// `Expiration time`
  String get expirationTime {
    return Intl.message(
      'Expiration time',
      name: 'expirationTime',
      desc: '',
      args: [],
    );
  }

  /// `Connections`
  String get connections {
    return Intl.message('Connections', name: 'connections', desc: '', args: []);
  }

  /// `See which apps connect where and how traffic is routed`
  String get connectionsDesc {
    return Intl.message(
      'See which apps connect where and how traffic is routed',
      name: 'connectionsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Connection`
  String get connectionDetails {
    return Intl.message(
      'Connection',
      name: 'connectionDetails',
      desc: '',
      args: [],
    );
  }

  /// `Filter by this value`
  String get connectionFilter {
    return Intl.message(
      'Filter by this value',
      name: 'connectionFilter',
      desc: '',
      args: [],
    );
  }

  /// `This can interrupt downloads and calls, including those hidden by filters.`
  String get connectionCloseWarning {
    return Intl.message(
      'This can interrupt downloads and calls, including those hidden by filters.',
      name: 'connectionCloseWarning',
      desc: '',
      args: [],
    );
  }

  /// `Close all`
  String get connectionCloseConfirm {
    return Intl.message(
      'Close all',
      name: 'connectionCloseConfirm',
      desc: '',
      args: [],
    );
  }

  /// `Proxy groups`
  String get connectionGroups {
    return Intl.message(
      'Proxy groups',
      name: 'connectionGroups',
      desc: '',
      args: [],
    );
  }

  /// `Outbound`
  String get connectionOutbound {
    return Intl.message(
      'Outbound',
      name: 'connectionOutbound',
      desc: '',
      args: [],
    );
  }

  /// `Destination`
  String get connectionDestination {
    return Intl.message(
      'Destination',
      name: 'connectionDestination',
      desc: '',
      args: [],
    );
  }

  /// `Application`
  String get connectionProcess {
    return Intl.message(
      'Application',
      name: 'connectionProcess',
      desc: '',
      args: [],
    );
  }

  /// `Route`
  String get connectionRoute {
    return Intl.message('Route', name: 'connectionRoute', desc: '', args: []);
  }

  /// `Matched rule`
  String get connectionRule {
    return Intl.message(
      'Matched rule',
      name: 'connectionRule',
      desc: '',
      args: [],
    );
  }

  /// `Close connection`
  String get connectionClose {
    return Intl.message(
      'Close connection',
      name: 'connectionClose',
      desc: '',
      args: [],
    );
  }

  /// `Could not close the connection`
  String get connectionCloseFailed {
    return Intl.message(
      'Could not close the connection',
      name: 'connectionCloseFailed',
      desc: '',
      args: [],
    );
  }

  /// `Could not close all connections`
  String get connectionsCloseFailed {
    return Intl.message(
      'Could not close all connections',
      name: 'connectionsCloseFailed',
      desc: '',
      args: [],
    );
  }

  /// `Direct`
  String get connectionDirect {
    return Intl.message('Direct', name: 'connectionDirect', desc: '', args: []);
  }

  /// `Route unknown`
  String get connectionRouteUnknown {
    return Intl.message(
      'Route unknown',
      name: 'connectionRouteUnknown',
      desc: '',
      args: [],
    );
  }

  /// `No active connections`
  String get connectionsEmpty {
    return Intl.message(
      'No active connections',
      name: 'connectionsEmpty',
      desc: '',
      args: [],
    );
  }

  /// `No connections recorded yet`
  String get connectionsLogEmpty {
    return Intl.message(
      'No connections recorded yet',
      name: 'connectionsLogEmpty',
      desc: '',
      args: [],
    );
  }

  /// `No matching connections`
  String get connectionsNotFound {
    return Intl.message(
      'No matching connections',
      name: 'connectionsNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Unable to retrieve connections`
  String get connectionsLoadFailed {
    return Intl.message(
      'Unable to retrieve connections',
      name: 'connectionsLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Active`
  String get connectionsActive {
    return Intl.message(
      'Active',
      name: 'connectionsActive',
      desc: '',
      args: [],
    );
  }

  /// `Log`
  String get connectionsLog {
    return Intl.message('Log', name: 'connectionsLog', desc: '', args: []);
  }

  /// `Intranet IP`
  String get intranetIP {
    return Intl.message('Intranet IP', name: 'intranetIP', desc: '', args: []);
  }

  /// `View`
  String get view {
    return Intl.message('View', name: 'view', desc: '', args: []);
  }

  /// `Cut`
  String get cut {
    return Intl.message('Cut', name: 'cut', desc: '', args: []);
  }

  /// `Copy`
  String get copy {
    return Intl.message('Copy', name: 'copy', desc: '', args: []);
  }

  /// `Paste`
  String get paste {
    return Intl.message('Paste', name: 'paste', desc: '', args: []);
  }

  /// `Test url`
  String get testUrl {
    return Intl.message('Test url', name: 'testUrl', desc: '', args: []);
  }

  /// `Sync`
  String get sync {
    return Intl.message('Sync', name: 'sync', desc: '', args: []);
  }

  /// `Hidden from recent tasks`
  String get exclude {
    return Intl.message(
      'Hidden from recent tasks',
      name: 'exclude',
      desc: '',
      args: [],
    );
  }

  /// `When the app is in the background, the app is hidden from the recent task`
  String get excludeDesc {
    return Intl.message(
      'When the app is in the background, the app is hidden from the recent task',
      name: 'excludeDesc',
      desc: '',
      args: [],
    );
  }

  /// `One column`
  String get oneColumn {
    return Intl.message('One column', name: 'oneColumn', desc: '', args: []);
  }

  /// `Two columns`
  String get twoColumns {
    return Intl.message('Two columns', name: 'twoColumns', desc: '', args: []);
  }

  /// `Three columns`
  String get threeColumns {
    return Intl.message(
      'Three columns',
      name: 'threeColumns',
      desc: '',
      args: [],
    );
  }

  /// `Four columns`
  String get fourColumns {
    return Intl.message(
      'Four columns',
      name: 'fourColumns',
      desc: '',
      args: [],
    );
  }

  /// `Standard`
  String get expand {
    return Intl.message('Standard', name: 'expand', desc: '', args: []);
  }

  /// `Shrink`
  String get shrink {
    return Intl.message('Shrink', name: 'shrink', desc: '', args: []);
  }

  /// `Min`
  String get min {
    return Intl.message('Min', name: 'min', desc: '', args: []);
  }

  /// `Oneline`
  String get oneline {
    return Intl.message('Oneline', name: 'oneline', desc: '', args: []);
  }

  /// `Tab`
  String get tab {
    return Intl.message('Tab', name: 'tab', desc: '', args: []);
  }

  /// `List`
  String get list {
    return Intl.message('List', name: 'list', desc: '', args: []);
  }

  /// `Delay`
  String get delay {
    return Intl.message('Delay', name: 'delay', desc: '', args: []);
  }

  /// `Style`
  String get style {
    return Intl.message('Style', name: 'style', desc: '', args: []);
  }

  /// `Size`
  String get size {
    return Intl.message('Size', name: 'size', desc: '', args: []);
  }

  /// `Sort`
  String get sort {
    return Intl.message('Sort', name: 'sort', desc: '', args: []);
  }

  /// `Columns`
  String get columns {
    return Intl.message('Columns', name: 'columns', desc: '', args: []);
  }

  /// `Proxies setting`
  String get proxiesSetting {
    return Intl.message(
      'Proxies setting',
      name: 'proxiesSetting',
      desc: '',
      args: [],
    );
  }

  /// `Proxy group`
  String get proxyGroup {
    return Intl.message('Proxy group', name: 'proxyGroup', desc: '', args: []);
  }

  /// `Go`
  String get go {
    return Intl.message('Go', name: 'go', desc: '', args: []);
  }

  /// `External link`
  String get externalLink {
    return Intl.message(
      'External link',
      name: 'externalLink',
      desc: '',
      args: [],
    );
  }

  /// `Contributors`
  String get otherContributors {
    return Intl.message(
      'Contributors',
      name: 'otherContributors',
      desc: '',
      args: [],
    );
  }

  /// `Auto close connections`
  String get autoCloseConnections {
    return Intl.message(
      'Auto close connections',
      name: 'autoCloseConnections',
      desc: '',
      args: [],
    );
  }

  /// `Close existing connections after switching servers, profiles or routing modes`
  String get autoCloseConnectionsDesc {
    return Intl.message(
      'Close existing connections after switching servers, profiles or routing modes',
      name: 'autoCloseConnectionsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Count only proxy traffic`
  String get onlyStatisticsProxy {
    return Intl.message(
      'Count only proxy traffic',
      name: 'onlyStatisticsProxy',
      desc: '',
      args: [],
    );
  }

  /// `When turned on, only proxy traffic will be counted in statistics`
  String get onlyStatisticsProxyDesc {
    return Intl.message(
      'When turned on, only proxy traffic will be counted in statistics',
      name: 'onlyStatisticsProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Crash reports`
  String get crashlytics {
    return Intl.message(
      'Crash reports',
      name: 'crashlytics',
      desc: '',
      args: [],
    );
  }

  /// `Automatically upload crash logs via Firebase Crashlytics; no sensitive data is included`
  String get crashlyticsDesc {
    return Intl.message(
      'Automatically upload crash logs via Firebase Crashlytics; no sensitive data is included',
      name: 'crashlyticsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Pure black mode`
  String get pureBlackMode {
    return Intl.message(
      'Pure black mode',
      name: 'pureBlackMode',
      desc: '',
      args: [],
    );
  }

  /// `Tcp keep alive interval`
  String get keepAliveIntervalDesc {
    return Intl.message(
      'Tcp keep alive interval',
      name: 'keepAliveIntervalDesc',
      desc: '',
      args: [],
    );
  }

  /// ` entries`
  String get entries {
    return Intl.message(' entries', name: 'entries', desc: '', args: []);
  }

  /// `Local`
  String get local {
    return Intl.message('Local', name: 'local', desc: '', args: []);
  }

  /// `Remote`
  String get remote {
    return Intl.message('Remote', name: 'remote', desc: '', args: []);
  }

  /// `Backup local data to WebDAV`
  String get remoteBackupDesc {
    return Intl.message(
      'Backup local data to WebDAV',
      name: 'remoteBackupDesc',
      desc: '',
      args: [],
    );
  }

  /// `Recovery data from WebDAV`
  String get remoteRecoveryDesc {
    return Intl.message(
      'Recovery data from WebDAV',
      name: 'remoteRecoveryDesc',
      desc: '',
      args: [],
    );
  }

  /// `Backup local data to local`
  String get localBackupDesc {
    return Intl.message(
      'Backup local data to local',
      name: 'localBackupDesc',
      desc: '',
      args: [],
    );
  }

  /// `Recovery data from file`
  String get localRecoveryDesc {
    return Intl.message(
      'Recovery data from file',
      name: 'localRecoveryDesc',
      desc: '',
      args: [],
    );
  }

  /// `Mode`
  String get mode {
    return Intl.message('Mode', name: 'mode', desc: '', args: []);
  }

  /// `Time`
  String get time {
    return Intl.message('Time', name: 'time', desc: '', args: []);
  }

  /// `Source`
  String get source {
    return Intl.message('Source', name: 'source', desc: '', args: []);
  }

  /// `All apps`
  String get allApps {
    return Intl.message('All apps', name: 'allApps', desc: '', args: []);
  }

  /// `Only third-party apps`
  String get onlyOtherApps {
    return Intl.message(
      'Only third-party apps',
      name: 'onlyOtherApps',
      desc: '',
      args: [],
    );
  }

  /// `Action`
  String get action {
    return Intl.message('Action', name: 'action', desc: '', args: []);
  }

  /// `Intelligent selection`
  String get intelligentSelected {
    return Intl.message(
      'Intelligent selection',
      name: 'intelligentSelected',
      desc: '',
      args: [],
    );
  }

  /// `Clipboard import`
  String get clipboardImport {
    return Intl.message(
      'Clipboard import',
      name: 'clipboardImport',
      desc: '',
      args: [],
    );
  }

  /// `Export clipboard`
  String get clipboardExport {
    return Intl.message(
      'Export clipboard',
      name: 'clipboardExport',
      desc: '',
      args: [],
    );
  }

  /// `Layout`
  String get layout {
    return Intl.message('Layout', name: 'layout', desc: '', args: []);
  }

  /// `Tight`
  String get tight {
    return Intl.message('Tight', name: 'tight', desc: '', args: []);
  }

  /// `Standard`
  String get standard {
    return Intl.message('Standard', name: 'standard', desc: '', args: []);
  }

  /// `Loose`
  String get loose {
    return Intl.message('Loose', name: 'loose', desc: '', args: []);
  }

  /// `Profiles sort`
  String get profilesSort {
    return Intl.message(
      'Profiles sort',
      name: 'profilesSort',
      desc: '',
      args: [],
    );
  }

  /// `Start`
  String get start {
    return Intl.message('Start', name: 'start', desc: '', args: []);
  }

  /// `Stop`
  String get stop {
    return Intl.message('Stop', name: 'stop', desc: '', args: []);
  }

  /// `Expand menu`
  String get expandNavigationRail {
    return Intl.message(
      'Expand menu',
      name: 'expandNavigationRail',
      desc: '',
      args: [],
    );
  }

  /// `Collapse menu`
  String get collapseNavigationRail {
    return Intl.message(
      'Collapse menu',
      name: 'collapseNavigationRail',
      desc: '',
      args: [],
    );
  }

  /// `Stop`
  String get stopRailVpn {
    return Intl.message('Stop', name: 'stopRailVpn', desc: '', args: []);
  }

  /// `Enable`
  String get enableVpn {
    return Intl.message('Enable', name: 'enableVpn', desc: '', args: []);
  }

  /// `Disable`
  String get disableVpn {
    return Intl.message('Disable', name: 'disableVpn', desc: '', args: []);
  }

  /// `Running`
  String get running {
    return Intl.message('Running', name: 'running', desc: '', args: []);
  }

  /// `Stopped`
  String get stopped {
    return Intl.message('Stopped', name: 'stopped', desc: '', args: []);
  }

  /// `Processing app related settings`
  String get appDesc {
    return Intl.message(
      'Processing app related settings',
      name: 'appDesc',
      desc: '',
      args: [],
    );
  }

  /// `Modify VPN related settings`
  String get vpnDesc {
    return Intl.message(
      'Modify VPN related settings',
      name: 'vpnDesc',
      desc: '',
      args: [],
    );
  }

  /// `Update DNS related settings`
  String get dnsDesc {
    return Intl.message(
      'Update DNS related settings',
      name: 'dnsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Key`
  String get key {
    return Intl.message('Key', name: 'key', desc: '', args: []);
  }

  /// `Value`
  String get value {
    return Intl.message('Value', name: 'value', desc: '', args: []);
  }

  /// `Add Hosts`
  String get hostsDesc {
    return Intl.message('Add Hosts', name: 'hostsDesc', desc: '', args: []);
  }

  /// `Changes take effect after restarting the VPN`
  String get vpnTip {
    return Intl.message(
      'Changes take effect after restarting the VPN',
      name: 'vpnTip',
      desc: '',
      args: [],
    );
  }

  /// `Auto routes all system traffic through VpnService`
  String get vpnEnableDesc {
    return Intl.message(
      'Auto routes all system traffic through VpnService',
      name: 'vpnEnableDesc',
      desc: '',
      args: [],
    );
  }

  /// `Options`
  String get options {
    return Intl.message('Options', name: 'options', desc: '', args: []);
  }

  /// `Loopback unlock tool`
  String get loopback {
    return Intl.message(
      'Loopback unlock tool',
      name: 'loopback',
      desc: '',
      args: [],
    );
  }

  /// `Used for UWP loopback unlocking`
  String get loopbackDesc {
    return Intl.message(
      'Used for UWP loopback unlocking',
      name: 'loopbackDesc',
      desc: '',
      args: [],
    );
  }

  /// `Sources`
  String get providers {
    return Intl.message('Sources', name: 'providers', desc: '', args: []);
  }

  /// `Proxy sources`
  String get proxyProviders {
    return Intl.message(
      'Proxy sources',
      name: 'proxyProviders',
      desc: '',
      args: [],
    );
  }

  /// `Rule sources`
  String get ruleProviders {
    return Intl.message(
      'Rule sources',
      name: 'ruleProviders',
      desc: '',
      args: [],
    );
  }

  /// `Override Dns`
  String get overrideDns {
    return Intl.message(
      'Override Dns',
      name: 'overrideDns',
      desc: '',
      args: [],
    );
  }

  /// `Turning it on will override the DNS options in the profile`
  String get overrideDnsDesc {
    return Intl.message(
      'Turning it on will override the DNS options in the profile',
      name: 'overrideDnsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Status`
  String get status {
    return Intl.message('Status', name: 'status', desc: '', args: []);
  }

  /// `System DNS will be used when turned off`
  String get statusDesc {
    return Intl.message(
      'System DNS will be used when turned off',
      name: 'statusDesc',
      desc: '',
      args: [],
    );
  }

  /// `Prioritize the use of DOH's http/3`
  String get preferH3Desc {
    return Intl.message(
      'Prioritize the use of DOH\'s http/3',
      name: 'preferH3Desc',
      desc: '',
      args: [],
    );
  }

  /// `Respect rules`
  String get respectRules {
    return Intl.message(
      'Respect rules',
      name: 'respectRules',
      desc: '',
      args: [],
    );
  }

  /// `DNS connection following rules, need to configure proxy-server-nameserver`
  String get respectRulesDesc {
    return Intl.message(
      'DNS connection following rules, need to configure proxy-server-nameserver',
      name: 'respectRulesDesc',
      desc: '',
      args: [],
    );
  }

  /// `DNS mode`
  String get dnsMode {
    return Intl.message('DNS mode', name: 'dnsMode', desc: '', args: []);
  }

  /// `Fakeip range`
  String get fakeipRange {
    return Intl.message(
      'Fakeip range',
      name: 'fakeipRange',
      desc: '',
      args: [],
    );
  }

  /// `Fakeip filter`
  String get fakeipFilter {
    return Intl.message(
      'Fakeip filter',
      name: 'fakeipFilter',
      desc: '',
      args: [],
    );
  }

  /// `Default nameserver`
  String get defaultNameserver {
    return Intl.message(
      'Default nameserver',
      name: 'defaultNameserver',
      desc: '',
      args: [],
    );
  }

  /// `For resolving DNS server`
  String get defaultNameserverDesc {
    return Intl.message(
      'For resolving DNS server',
      name: 'defaultNameserverDesc',
      desc: '',
      args: [],
    );
  }

  /// `Nameserver`
  String get nameserver {
    return Intl.message('Nameserver', name: 'nameserver', desc: '', args: []);
  }

  /// `For resolving domain`
  String get nameserverDesc {
    return Intl.message(
      'For resolving domain',
      name: 'nameserverDesc',
      desc: '',
      args: [],
    );
  }

  /// `Use hosts`
  String get useHosts {
    return Intl.message('Use hosts', name: 'useHosts', desc: '', args: []);
  }

  /// `Use system hosts`
  String get useSystemHosts {
    return Intl.message(
      'Use system hosts',
      name: 'useSystemHosts',
      desc: '',
      args: [],
    );
  }

  /// `Nameserver policy`
  String get nameserverPolicy {
    return Intl.message(
      'Nameserver policy',
      name: 'nameserverPolicy',
      desc: '',
      args: [],
    );
  }

  /// `Specify the corresponding nameserver policy`
  String get nameserverPolicyDesc {
    return Intl.message(
      'Specify the corresponding nameserver policy',
      name: 'nameserverPolicyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Proxy nameserver`
  String get proxyNameserver {
    return Intl.message(
      'Proxy nameserver',
      name: 'proxyNameserver',
      desc: '',
      args: [],
    );
  }

  /// `Domain for resolving proxy nodes`
  String get proxyNameserverDesc {
    return Intl.message(
      'Domain for resolving proxy nodes',
      name: 'proxyNameserverDesc',
      desc: '',
      args: [],
    );
  }

  /// `Fallback`
  String get fallback {
    return Intl.message('Fallback', name: 'fallback', desc: '', args: []);
  }

  /// `Generally use offshore DNS`
  String get fallbackDesc {
    return Intl.message(
      'Generally use offshore DNS',
      name: 'fallbackDesc',
      desc: '',
      args: [],
    );
  }

  /// `Fallback filter`
  String get fallbackFilter {
    return Intl.message(
      'Fallback filter',
      name: 'fallbackFilter',
      desc: '',
      args: [],
    );
  }

  /// `Geoip code`
  String get geoipCode {
    return Intl.message('Geoip code', name: 'geoipCode', desc: '', args: []);
  }

  /// `Ipcidr`
  String get ipcidr {
    return Intl.message('Ipcidr', name: 'ipcidr', desc: '', args: []);
  }

  /// `Domain`
  String get domain {
    return Intl.message('Domain', name: 'domain', desc: '', args: []);
  }

  /// `Reset`
  String get reset {
    return Intl.message('Reset', name: 'reset', desc: '', args: []);
  }

  /// `Show/Hide`
  String get action_view {
    return Intl.message('Show/Hide', name: 'action_view', desc: '', args: []);
  }

  /// `Start/Stop`
  String get action_start {
    return Intl.message('Start/Stop', name: 'action_start', desc: '', args: []);
  }

  /// `Profile rules determine which location handles each connection.`
  String get ruleModeDescription {
    return Intl.message(
      'Profile rules determine which location handles each connection.',
      name: 'ruleModeDescription',
      desc: '',
      args: [],
    );
  }

  /// `All VPN traffic goes through one selected location. Profile rules are ignored.`
  String get globalModeDescription {
    return Intl.message(
      'All VPN traffic goes through one selected location. Profile rules are ignored.',
      name: 'globalModeDescription',
      desc: '',
      args: [],
    );
  }

  /// `Switch mode`
  String get action_mode {
    return Intl.message('Switch mode', name: 'action_mode', desc: '', args: []);
  }

  /// `System proxy`
  String get action_proxy {
    return Intl.message(
      'System proxy',
      name: 'action_proxy',
      desc: '',
      args: [],
    );
  }

  /// `TUN`
  String get action_tun {
    return Intl.message('TUN', name: 'action_tun', desc: '', args: []);
  }

  /// `Disclaimer`
  String get disclaimer {
    return Intl.message('Disclaimer', name: 'disclaimer', desc: '', args: []);
  }

  /// `This software is only used for non-commercial purposes such as learning exchanges and scientific research. It is strictly prohibited to use this software for commercial purposes. Any commercial activity, if any, has nothing to do with this software.`
  String get disclaimerDesc {
    return Intl.message(
      'This software is only used for non-commercial purposes such as learning exchanges and scientific research. It is strictly prohibited to use this software for commercial purposes. Any commercial activity, if any, has nothing to do with this software.',
      name: 'disclaimerDesc',
      desc: '',
      args: [],
    );
  }

  /// `Agree`
  String get agree {
    return Intl.message('Agree', name: 'agree', desc: '', args: []);
  }

  /// `Hotkey Management`
  String get hotkeyManagement {
    return Intl.message(
      'Hotkey Management',
      name: 'hotkeyManagement',
      desc: '',
      args: [],
    );
  }

  /// `Use keyboard to control applications`
  String get hotkeyManagementDesc {
    return Intl.message(
      'Use keyboard to control applications',
      name: 'hotkeyManagementDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please press the keyboard.`
  String get pressKeyboard {
    return Intl.message(
      'Please press the keyboard.',
      name: 'pressKeyboard',
      desc: '',
      args: [],
    );
  }

  /// `Please enter the correct hotkey`
  String get inputCorrectHotkey {
    return Intl.message(
      'Please enter the correct hotkey',
      name: 'inputCorrectHotkey',
      desc: '',
      args: [],
    );
  }

  /// `Hotkey conflict`
  String get hotkeyConflict {
    return Intl.message(
      'Hotkey conflict',
      name: 'hotkeyConflict',
      desc: '',
      args: [],
    );
  }

  /// `Remove`
  String get remove {
    return Intl.message('Remove', name: 'remove', desc: '', args: []);
  }

  /// `No HotKey`
  String get noHotKey {
    return Intl.message('No HotKey', name: 'noHotKey', desc: '', args: []);
  }

  /// `No network`
  String get noNetwork {
    return Intl.message('No network', name: 'noNetwork', desc: '', args: []);
  }

  /// `Allow IPv6 inbound`
  String get ipv6InboundDesc {
    return Intl.message(
      'Allow IPv6 inbound',
      name: 'ipv6InboundDesc',
      desc: '',
      args: [],
    );
  }

  /// `Export logs`
  String get exportLogs {
    return Intl.message('Export logs', name: 'exportLogs', desc: '', args: []);
  }

  /// `Export Success`
  String get exportSuccess {
    return Intl.message(
      'Export Success',
      name: 'exportSuccess',
      desc: '',
      args: [],
    );
  }

  /// `Icon style`
  String get iconStyle {
    return Intl.message('Icon style', name: 'iconStyle', desc: '', args: []);
  }

  /// `Icon`
  String get onlyIcon {
    return Intl.message('Icon', name: 'onlyIcon', desc: '', args: []);
  }

  /// `None`
  String get noIcon {
    return Intl.message('None', name: 'noIcon', desc: '', args: []);
  }

  /// `Stack mode`
  String get stackMode {
    return Intl.message('Stack mode', name: 'stackMode', desc: '', args: []);
  }

  /// `Network`
  String get network {
    return Intl.message('Network', name: 'network', desc: '', args: []);
  }

  /// `Modify network-related settings`
  String get networkDesc {
    return Intl.message(
      'Modify network-related settings',
      name: 'networkDesc',
      desc: '',
      args: [],
    );
  }

  /// `Bypass domain`
  String get bypassDomain {
    return Intl.message(
      'Bypass domain',
      name: 'bypassDomain',
      desc: '',
      args: [],
    );
  }

  /// `Only takes effect when the system proxy is enabled`
  String get bypassDomainDesc {
    return Intl.message(
      'Only takes effect when the system proxy is enabled',
      name: 'bypassDomainDesc',
      desc: '',
      args: [],
    );
  }

  /// `Make sure to reset`
  String get resetTip {
    return Intl.message(
      'Make sure to reset',
      name: 'resetTip',
      desc: '',
      args: [],
    );
  }

  /// `RegExp`
  String get regExp {
    return Intl.message('RegExp', name: 'regExp', desc: '', args: []);
  }

  /// `Icon`
  String get icon {
    return Intl.message('Icon', name: 'icon', desc: '', args: []);
  }

  /// `Custom location layout`
  String get customLocationsView {
    return Intl.message(
      'Custom location layout',
      name: 'customLocationsView',
      desc: '',
      args: [],
    );
  }

  /// `Only for this subscription. Saved across updates.`
  String get customLocationsViewDesc {
    return Intl.message(
      'Only for this subscription. Saved across updates.',
      name: 'customLocationsViewDesc',
      desc: '',
      args: [],
    );
  }

  /// `Group icons`
  String get groupIcons {
    return Intl.message('Group icons', name: 'groupIcons', desc: '', args: []);
  }

  /// `Match group names in all profiles`
  String get groupIconsDesc {
    return Intl.message(
      'Match group names in all profiles',
      name: 'groupIconsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Show group icons`
  String get showGroupIcons {
    return Intl.message(
      'Show group icons',
      name: 'showGroupIcons',
      desc: '',
      args: [],
    );
  }

  /// `Icon configuration`
  String get iconConfiguration {
    return Intl.message(
      'Icon configuration',
      name: 'iconConfiguration',
      desc: '',
      args: [],
    );
  }

  /// `No data`
  String get noData {
    return Intl.message('No data', name: 'noData', desc: '', args: []);
  }

  /// `Admin auto launch`
  String get adminAutoLaunch {
    return Intl.message(
      'Admin auto launch',
      name: 'adminAutoLaunch',
      desc: '',
      args: [],
    );
  }

  /// `Boot up by using admin mode`
  String get adminAutoLaunchDesc {
    return Intl.message(
      'Boot up by using admin mode',
      name: 'adminAutoLaunchDesc',
      desc: '',
      args: [],
    );
  }

  /// `FontFamily`
  String get fontFamily {
    return Intl.message('FontFamily', name: 'fontFamily', desc: '', args: []);
  }

  /// `System font`
  String get systemFont {
    return Intl.message('System font', name: 'systemFont', desc: '', args: []);
  }

  /// `Toggle`
  String get toggle {
    return Intl.message('Toggle', name: 'toggle', desc: '', args: []);
  }

  /// `System`
  String get system {
    return Intl.message('System', name: 'system', desc: '', args: []);
  }

  /// `Route mode`
  String get routeMode {
    return Intl.message('Route mode', name: 'routeMode', desc: '', args: []);
  }

  /// `Bypass private route address`
  String get routeMode_bypassPrivate {
    return Intl.message(
      'Bypass private route address',
      name: 'routeMode_bypassPrivate',
      desc: '',
      args: [],
    );
  }

  /// `Use config`
  String get routeMode_config {
    return Intl.message(
      'Use config',
      name: 'routeMode_config',
      desc: '',
      args: [],
    );
  }

  /// `Route address`
  String get routeAddress {
    return Intl.message(
      'Route address',
      name: 'routeAddress',
      desc: '',
      args: [],
    );
  }

  /// `Config listen route address`
  String get routeAddressDesc {
    return Intl.message(
      'Config listen route address',
      name: 'routeAddressDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please enter the admin password`
  String get pleaseInputAdminPassword {
    return Intl.message(
      'Please enter the admin password',
      name: 'pleaseInputAdminPassword',
      desc: '',
      args: [],
    );
  }

  /// `Copying environment variables`
  String get copyEnvVar {
    return Intl.message(
      'Copying environment variables',
      name: 'copyEnvVar',
      desc: '',
      args: [],
    );
  }

  /// `Memory info`
  String get memoryInfo {
    return Intl.message('Memory info', name: 'memoryInfo', desc: '', args: []);
  }

  /// `Discard`
  String get discardChanges {
    return Intl.message('Discard', name: 'discardChanges', desc: '', args: []);
  }

  /// `Cancel`
  String get cancel {
    return Intl.message('Cancel', name: 'cancel', desc: '', args: []);
  }

  /// `The file has been modified. Do you want to save the changes?`
  String get fileIsUpdate {
    return Intl.message(
      'The file has been modified. Do you want to save the changes?',
      name: 'fileIsUpdate',
      desc: '',
      args: [],
    );
  }

  /// `The profile has been modified. Do you want to disable auto update?`
  String get profileHasUpdate {
    return Intl.message(
      'The profile has been modified. Do you want to disable auto update?',
      name: 'profileHasUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Do you want to cache the changes?`
  String get hasCacheChange {
    return Intl.message(
      'Do you want to cache the changes?',
      name: 'hasCacheChange',
      desc: '',
      args: [],
    );
  }

  /// `Copy success`
  String get copySuccess {
    return Intl.message(
      'Copy success',
      name: 'copySuccess',
      desc: '',
      args: [],
    );
  }

  /// `Subscription link copied to clipboard`
  String get subscriptionLinkCopied {
    return Intl.message(
      'Subscription link copied to clipboard',
      name: 'subscriptionLinkCopied',
      desc: '',
      args: [],
    );
  }

  /// `Copy link`
  String get copyLink {
    return Intl.message('Copy link', name: 'copyLink', desc: '', args: []);
  }

  /// `Export file`
  String get exportFile {
    return Intl.message('Export file', name: 'exportFile', desc: '', args: []);
  }

  /// `The cache is corrupt. Do you want to clear it?`
  String get cacheCorrupt {
    return Intl.message(
      'The cache is corrupt. Do you want to clear it?',
      name: 'cacheCorrupt',
      desc: '',
      args: [],
    );
  }

  /// `Relying on third-party api is for reference only`
  String get detectionTip {
    return Intl.message(
      'Relying on third-party api is for reference only',
      name: 'detectionTip',
      desc: '',
      args: [],
    );
  }

  /// `Please wait 15 seconds before refreshing again`
  String get tooFrequentOperation {
    return Intl.message(
      'Please wait 15 seconds before refreshing again',
      name: 'tooFrequentOperation',
      desc: '',
      args: [],
    );
  }

  /// `Listen`
  String get listen {
    return Intl.message('Listen', name: 'listen', desc: '', args: []);
  }

  /// `undo`
  String get undo {
    return Intl.message('undo', name: 'undo', desc: '', args: []);
  }

  /// `redo`
  String get redo {
    return Intl.message('redo', name: 'redo', desc: '', args: []);
  }

  /// `none`
  String get none {
    return Intl.message('none', name: 'none', desc: '', args: []);
  }

  /// `Core configuration`
  String get basicConfig {
    return Intl.message(
      'Core configuration',
      name: 'basicConfig',
      desc: '',
      args: [],
    );
  }

  /// `Override network, DNS, and core settings`
  String get basicConfigDesc {
    return Intl.message(
      'Override network, DNS, and core settings',
      name: 'basicConfigDesc',
      desc: '',
      args: [],
    );
  }

  /// `{count} items have been selected`
  String selectedCountTitle(Object count) {
    return Intl.message(
      '$count items have been selected',
      name: 'selectedCountTitle',
      desc: '',
      args: [count],
    );
  }

  /// `Add rule`
  String get addRule {
    return Intl.message('Add rule', name: 'addRule', desc: '', args: []);
  }

  /// `Rule name`
  String get ruleName {
    return Intl.message('Rule name', name: 'ruleName', desc: '', args: []);
  }

  /// `Content`
  String get content {
    return Intl.message('Content', name: 'content', desc: '', args: []);
  }

  /// `Sub rule`
  String get subRule {
    return Intl.message('Sub rule', name: 'subRule', desc: '', args: []);
  }

  /// `Rule target`
  String get ruleTarget {
    return Intl.message('Rule target', name: 'ruleTarget', desc: '', args: []);
  }

  /// `Source IP`
  String get sourceIp {
    return Intl.message('Source IP', name: 'sourceIp', desc: '', args: []);
  }

  /// `No resolve IP`
  String get noResolve {
    return Intl.message('No resolve IP', name: 'noResolve', desc: '', args: []);
  }

  /// `Get original rules`
  String get getOriginRules {
    return Intl.message(
      'Get original rules',
      name: 'getOriginRules',
      desc: '',
      args: [],
    );
  }

  /// `Override the original rule`
  String get overrideOriginRules {
    return Intl.message(
      'Override the original rule',
      name: 'overrideOriginRules',
      desc: '',
      args: [],
    );
  }

  /// `Attach on the original rules`
  String get addedOriginRules {
    return Intl.message(
      'Attach on the original rules',
      name: 'addedOriginRules',
      desc: '',
      args: [],
    );
  }

  /// `Enable override`
  String get enableOverride {
    return Intl.message(
      'Enable override',
      name: 'enableOverride',
      desc: '',
      args: [],
    );
  }

  /// `Do you want to save the changes?`
  String get saveChanges {
    return Intl.message(
      'Do you want to save the changes?',
      name: 'saveChanges',
      desc: '',
      args: [],
    );
  }

  /// `Modify general settings`
  String get generalDesc {
    return Intl.message(
      'Modify general settings',
      name: 'generalDesc',
      desc: '',
      args: [],
    );
  }

  /// `There is a certain performance loss after opening`
  String get findProcessModeDesc {
    return Intl.message(
      'There is a certain performance loss after opening',
      name: 'findProcessModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Less motion when switching sections, expanding lists and loading`
  String get reduceMotionDesc {
    return Intl.message(
      'Less motion when switching sections, expanding lists and loading',
      name: 'reduceMotionDesc',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to save?`
  String get saveTip {
    return Intl.message(
      'Are you sure you want to save?',
      name: 'saveTip',
      desc: '',
      args: [],
    );
  }

  /// `Color schemes`
  String get colorSchemes {
    return Intl.message(
      'Color schemes',
      name: 'colorSchemes',
      desc: '',
      args: [],
    );
  }

  /// `Palette`
  String get palette {
    return Intl.message('Palette', name: 'palette', desc: '', args: []);
  }

  /// `TonalSpot`
  String get tonalSpotScheme {
    return Intl.message(
      'TonalSpot',
      name: 'tonalSpotScheme',
      desc: '',
      args: [],
    );
  }

  /// `Fidelity`
  String get fidelityScheme {
    return Intl.message('Fidelity', name: 'fidelityScheme', desc: '', args: []);
  }

  /// `Monochrome`
  String get monochromeScheme {
    return Intl.message(
      'Monochrome',
      name: 'monochromeScheme',
      desc: '',
      args: [],
    );
  }

  /// `Neutral`
  String get neutralScheme {
    return Intl.message('Neutral', name: 'neutralScheme', desc: '', args: []);
  }

  /// `Vibrant`
  String get vibrantScheme {
    return Intl.message('Vibrant', name: 'vibrantScheme', desc: '', args: []);
  }

  /// `Expressive`
  String get expressiveScheme {
    return Intl.message(
      'Expressive',
      name: 'expressiveScheme',
      desc: '',
      args: [],
    );
  }

  /// `Content`
  String get contentScheme {
    return Intl.message('Content', name: 'contentScheme', desc: '', args: []);
  }

  /// `Rainbow`
  String get rainbowScheme {
    return Intl.message('Rainbow', name: 'rainbowScheme', desc: '', args: []);
  }

  /// `FruitSalad`
  String get fruitSaladScheme {
    return Intl.message(
      'FruitSalad',
      name: 'fruitSaladScheme',
      desc: '',
      args: [],
    );
  }

  /// `Developer mode`
  String get developerMode {
    return Intl.message(
      'Developer mode',
      name: 'developerMode',
      desc: '',
      args: [],
    );
  }

  /// `Developer mode is enabled.`
  String get developerModeEnableTip {
    return Intl.message(
      'Developer mode is enabled.',
      name: 'developerModeEnableTip',
      desc: '',
      args: [],
    );
  }

  /// `Message test`
  String get messageTest {
    return Intl.message(
      'Message test',
      name: 'messageTest',
      desc: '',
      args: [],
    );
  }

  /// `This is a message.`
  String get messageTestTip {
    return Intl.message(
      'This is a message.',
      name: 'messageTestTip',
      desc: '',
      args: [],
    );
  }

  /// `Crash test`
  String get crashTest {
    return Intl.message('Crash test', name: 'crashTest', desc: '', args: []);
  }

  /// `Clear Data`
  String get clearData {
    return Intl.message('Clear Data', name: 'clearData', desc: '', args: []);
  }

  /// `This will delete all app data and restart the application. Are you sure?`
  String get clearDataTip {
    return Intl.message(
      'This will delete all app data and restart the application. Are you sure?',
      name: 'clearDataTip',
      desc: '',
      args: [],
    );
  }

  /// `Text size`
  String get textScale {
    return Intl.message('Text size', name: 'textScale', desc: '', args: []);
  }

  /// `Data limit reached`
  String get trafficExhausted {
    return Intl.message(
      'Data limit reached',
      name: 'trafficExhausted',
      desc: '',
      args: [],
    );
  }

  /// `Actions for profile {name}`
  String profileActions(String name) {
    return Intl.message(
      'Actions for profile $name',
      name: 'profileActions',
      desc: '',
      args: [name],
    );
  }

  /// `Delete selected color`
  String get deleteSelectedColor {
    return Intl.message(
      'Delete selected color',
      name: 'deleteSelectedColor',
      desc: '',
      args: [],
    );
  }

  /// `Internet`
  String get internet {
    return Intl.message('Internet', name: 'internet', desc: '', args: []);
  }

  /// `System APP`
  String get systemApp {
    return Intl.message('System APP', name: 'systemApp', desc: '', args: []);
  }

  /// `No network APP`
  String get noNetworkApp {
    return Intl.message(
      'No network APP',
      name: 'noNetworkApp',
      desc: '',
      args: [],
    );
  }

  /// `Contact me`
  String get contactMe {
    return Intl.message('Contact me', name: 'contactMe', desc: '', args: []);
  }

  /// `Recovery strategy`
  String get recoveryStrategy {
    return Intl.message(
      'Recovery strategy',
      name: 'recoveryStrategy',
      desc: '',
      args: [],
    );
  }

  /// `Override`
  String get recoveryStrategy_override {
    return Intl.message(
      'Override',
      name: 'recoveryStrategy_override',
      desc: '',
      args: [],
    );
  }

  /// `Compatible`
  String get recoveryStrategy_compatible {
    return Intl.message(
      'Compatible',
      name: 'recoveryStrategy_compatible',
      desc: '',
      args: [],
    );
  }

  /// `Logs test`
  String get logsTest {
    return Intl.message('Logs test', name: 'logsTest', desc: '', args: []);
  }

  /// `{label} cannot be empty`
  String emptyTip(Object label) {
    return Intl.message(
      '$label cannot be empty',
      name: 'emptyTip',
      desc: '',
      args: [label],
    );
  }

  /// `{label} must be a url`
  String urlTip(Object label) {
    return Intl.message(
      '$label must be a url',
      name: 'urlTip',
      desc: '',
      args: [label],
    );
  }

  /// `{label} must be a number`
  String numberTip(Object label) {
    return Intl.message(
      '$label must be a number',
      name: 'numberTip',
      desc: '',
      args: [label],
    );
  }

  /// `Interval`
  String get interval {
    return Intl.message('Interval', name: 'interval', desc: '', args: []);
  }

  /// `Current {label} already exists`
  String existsTip(Object label) {
    return Intl.message(
      'Current $label already exists',
      name: 'existsTip',
      desc: '',
      args: [label],
    );
  }

  /// `Are you sure you want to delete the current {label}?`
  String deleteTip(Object label) {
    return Intl.message(
      'Are you sure you want to delete the current $label?',
      name: 'deleteTip',
      desc: '',
      args: [label],
    );
  }

  /// `Are you sure you want to delete the selected {label}?`
  String deleteMultipTip(Object label) {
    return Intl.message(
      'Are you sure you want to delete the selected $label?',
      name: 'deleteMultipTip',
      desc: '',
      args: [label],
    );
  }

  /// `No {label} at the moment`
  String nullTip(Object label) {
    return Intl.message(
      'No $label at the moment',
      name: 'nullTip',
      desc: '',
      args: [label],
    );
  }

  /// `No scripts`
  String get nullScriptTip {
    return Intl.message(
      'No scripts',
      name: 'nullScriptTip',
      desc: '',
      args: [],
    );
  }

  /// `Script`
  String get script {
    return Intl.message('Script', name: 'script', desc: '', args: []);
  }

  /// `Color`
  String get color {
    return Intl.message('Color', name: 'color', desc: '', args: []);
  }

  /// `Rename`
  String get rename {
    return Intl.message('Rename', name: 'rename', desc: '', args: []);
  }

  /// `Unnamed`
  String get unnamed {
    return Intl.message('Unnamed', name: 'unnamed', desc: '', args: []);
  }

  /// `Please enter a script name`
  String get pleaseEnterScriptName {
    return Intl.message(
      'Please enter a script name',
      name: 'pleaseEnterScriptName',
      desc: '',
      args: [],
    );
  }

  /// `Does not take effect in script mode`
  String get overrideInvalidTip {
    return Intl.message(
      'Does not take effect in script mode',
      name: 'overrideInvalidTip',
      desc: '',
      args: [],
    );
  }

  /// `Mixed Port`
  String get mixedPort {
    return Intl.message('Mixed Port', name: 'mixedPort', desc: '', args: []);
  }

  /// `Socks Port`
  String get socksPort {
    return Intl.message('Socks Port', name: 'socksPort', desc: '', args: []);
  }

  /// `Redir Port`
  String get redirPort {
    return Intl.message('Redir Port', name: 'redirPort', desc: '', args: []);
  }

  /// `Tproxy Port`
  String get tproxyPort {
    return Intl.message('Tproxy Port', name: 'tproxyPort', desc: '', args: []);
  }

  /// `{label} must be between 1024 and 49151`
  String portTip(Object label) {
    return Intl.message(
      '$label must be between 1024 and 49151',
      name: 'portTip',
      desc: '',
      args: [label],
    );
  }

  /// `Please enter a different port`
  String get portConflictTip {
    return Intl.message(
      'Please enter a different port',
      name: 'portConflictTip',
      desc: '',
      args: [],
    );
  }

  /// `Import`
  String get import {
    return Intl.message('Import', name: 'import', desc: '', args: []);
  }

  /// `Import from file`
  String get importFile {
    return Intl.message(
      'Import from file',
      name: 'importFile',
      desc: '',
      args: [],
    );
  }

  /// `Import from URL`
  String get importUrl {
    return Intl.message(
      'Import from URL',
      name: 'importUrl',
      desc: '',
      args: [],
    );
  }

  /// `Auto set system DNS`
  String get autoSetSystemDns {
    return Intl.message(
      'Auto set system DNS',
      name: 'autoSetSystemDns',
      desc: '',
      args: [],
    );
  }

  /// `Change Server`
  String get changeServer {
    return Intl.message(
      'Change Server',
      name: 'changeServer',
      desc: '',
      args: [],
    );
  }

  /// `Change`
  String get change {
    return Intl.message('Change', name: 'change', desc: '', args: []);
  }

  /// `Add Profile`
  String get addProfile {
    return Intl.message('Add Profile', name: 'addProfile', desc: '', args: []);
  }

  /// `Start with a profile`
  String get profileOnboardingTitle {
    return Intl.message(
      'Start with a profile',
      name: 'profileOnboardingTitle',
      desc: '',
      args: [],
    );
  }

  /// `A profile contains the connection settings and locations needed to use the VPN.`
  String get profileOnboardingMessage {
    return Intl.message(
      'A profile contains the connection settings and locations needed to use the VPN.',
      name: 'profileOnboardingMessage',
      desc: '',
      args: [],
    );
  }

  /// `Traffic`
  String get traffic {
    return Intl.message('Traffic', name: 'traffic', desc: '', args: []);
  }

  /// `Subscription`
  String get subscription {
    return Intl.message(
      'Subscription',
      name: 'subscription',
      desc: '',
      args: [],
    );
  }

  /// `Active`
  String get subscriptionActive {
    return Intl.message(
      'Active',
      name: 'subscriptionActive',
      desc: '',
      args: [],
    );
  }

  /// `Expired`
  String get subscriptionExpiredStatus {
    return Intl.message(
      'Expired',
      name: 'subscriptionExpiredStatus',
      desc: '',
      args: [],
    );
  }

  /// `B`
  String get byteUnit {
    return Intl.message('B', name: 'byteUnit', desc: '', args: []);
  }

  /// `KB`
  String get kilobyteUnit {
    return Intl.message('KB', name: 'kilobyteUnit', desc: '', args: []);
  }

  /// `MB`
  String get megabyteUnit {
    return Intl.message('MB', name: 'megabyteUnit', desc: '', args: []);
  }

  /// `GB`
  String get gigabyteUnit {
    return Intl.message('GB', name: 'gigabyteUnit', desc: '', args: []);
  }

  /// `TB`
  String get terabyteUnit {
    return Intl.message('TB', name: 'terabyteUnit', desc: '', args: []);
  }

  /// `Unlimited Traffic`
  String get trafficUnlimited {
    return Intl.message(
      'Unlimited Traffic',
      name: 'trafficUnlimited',
      desc: '',
      args: [],
    );
  }

  /// `Lifetime Subscription`
  String get subscriptionEternal {
    return Intl.message(
      'Lifetime Subscription',
      name: 'subscriptionEternal',
      desc: '',
      args: [],
    );
  }

  /// `Validity`
  String get subscriptionValidity {
    return Intl.message(
      'Validity',
      name: 'subscriptionValidity',
      desc: '',
      args: [],
    );
  }

  /// `Until {date}`
  String subscriptionUntil(String date) {
    return Intl.message(
      'Until $date',
      name: 'subscriptionUntil',
      desc: '',
      args: [date],
    );
  }

  /// `{days} d left`
  String subscriptionDaysLeft(String days) {
    return Intl.message(
      '$days d left',
      name: 'subscriptionDaysLeft',
      desc: '',
      args: [days],
    );
  }

  /// `Expires today`
  String get subscriptionEndsToday {
    return Intl.message(
      'Expires today',
      name: 'subscriptionEndsToday',
      desc: '',
      args: [],
    );
  }

  /// `of {total}`
  String subscriptionTrafficLimit(String total) {
    return Intl.message(
      'of $total',
      name: 'subscriptionTrafficLimit',
      desc: '',
      args: [total],
    );
  }

  /// `Traffic resets today`
  String get subscriptionRefillToday {
    return Intl.message(
      'Traffic resets today',
      name: 'subscriptionRefillToday',
      desc: '',
      args: [],
    );
  }

  /// `Traffic resets tomorrow`
  String get subscriptionRefillTomorrow {
    return Intl.message(
      'Traffic resets tomorrow',
      name: 'subscriptionRefillTomorrow',
      desc: '',
      args: [],
    );
  }

  /// `Traffic resets {date}`
  String subscriptionRefillOn(String date) {
    return Intl.message(
      'Traffic resets $date',
      name: 'subscriptionRefillOn',
      desc: '',
      args: [date],
    );
  }

  /// `Manage`
  String get manageProfiles {
    return Intl.message('Manage', name: 'manageProfiles', desc: '', args: []);
  }

  /// `Edit profile`
  String get editProfile {
    return Intl.message(
      'Edit profile',
      name: 'editProfile',
      desc: '',
      args: [],
    );
  }

  /// `Lifetime`
  String get subscriptionLifetime {
    return Intl.message(
      'Lifetime',
      name: 'subscriptionLifetime',
      desc: '',
      args: [],
    );
  }

  /// `Expires on`
  String get expiresOn {
    return Intl.message('Expires on', name: 'expiresOn', desc: '', args: []);
  }

  /// `until`
  String get untilDate {
    return Intl.message('until', name: 'untilDate', desc: '', args: []);
  }

  /// `Remaining`
  String get remaining {
    return Intl.message('Remaining', name: 'remaining', desc: '', args: []);
  }

  /// `Remaining`
  String get remainingSingular {
    return Intl.message(
      'Remaining',
      name: 'remainingSingular',
      desc: '',
      args: [],
    );
  }

  /// `Remaining`
  String get remainingPlural {
    return Intl.message(
      'Remaining',
      name: 'remainingPlural',
      desc: '',
      args: [],
    );
  }

  /// `QR code not found`
  String get qrNotFound {
    return Intl.message(
      'QR code not found',
      name: 'qrNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Success`
  String get successTitle {
    return Intl.message('Success', name: 'successTitle', desc: '', args: []);
  }

  /// `Sent successfully`
  String get sentSuccessfullyMessage {
    return Intl.message(
      'Sent successfully',
      name: 'sentSuccessfullyMessage',
      desc: '',
      args: [],
    );
  }

  /// `Error`
  String get errorTitle {
    return Intl.message('Error', name: 'errorTitle', desc: '', args: []);
  }

  /// `Invalid QR code`
  String get invalidQrMessage {
    return Intl.message(
      'Invalid QR code',
      name: 'invalidQrMessage',
      desc: '',
      args: [],
    );
  }

  /// `Send to TV`
  String get sendToTvTitle {
    return Intl.message(
      'Send to TV',
      name: 'sendToTvTitle',
      desc: '',
      args: [],
    );
  }

  /// `Another way`
  String get otherAddMethods {
    return Intl.message(
      'Another way',
      name: 'otherAddMethods',
      desc: '',
      args: [],
    );
  }

  /// `Add from Phone`
  String get addFromPhoneTitle {
    return Intl.message(
      'Add from Phone',
      name: 'addFromPhoneTitle',
      desc: '',
      args: [],
    );
  }

  /// `Scan QR code with phone`
  String get addFromPhoneSubtitle {
    return Intl.message(
      'Scan QR code with phone',
      name: 'addFromPhoneSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `Paste`
  String get pasteFromClipboard {
    return Intl.message(
      'Paste',
      name: 'pasteFromClipboard',
      desc: '',
      args: [],
    );
  }

  /// `Lifetime Subscription`
  String get subscriptionUnlimited {
    return Intl.message(
      'Lifetime Subscription',
      name: 'subscriptionUnlimited',
      desc: '',
      args: [],
    );
  }

  /// `Updated`
  String get updated {
    return Intl.message('Updated', name: 'updated', desc: '', args: []);
  }

  /// `Select Profile`
  String get selectProfile {
    return Intl.message(
      'Select Profile',
      name: 'selectProfile',
      desc: '',
      args: [],
    );
  }

  /// `Switch profile`
  String get switchProfile {
    return Intl.message(
      'Switch profile',
      name: 'switchProfile',
      desc: '',
      args: [],
    );
  }

  /// `Delete profile “{name}”?`
  String deleteProfileConfirmation(String name) {
    return Intl.message(
      'Delete profile “$name”?',
      name: 'deleteProfileConfirmation',
      desc: '',
      args: [name],
    );
  }

  /// `Could not open the link on this device`
  String get openLinkFailed {
    return Intl.message(
      'Could not open the link on this device',
      name: 'openLinkFailed',
      desc: '',
      args: [],
    );
  }

  /// `Send to TV`
  String get sendToTv {
    return Intl.message('Send to TV', name: 'sendToTv', desc: '', args: []);
  }

  /// `Support`
  String get support {
    return Intl.message('Support', name: 'support', desc: '', args: []);
  }

  /// `Have questions? Contact support and we’ll help you find a solution.`
  String get supportMessage {
    return Intl.message(
      'Have questions? Contact support and we’ll help you find a solution.',
      name: 'supportMessage',
      desc: '',
      args: [],
    );
  }

  /// `Write`
  String get writeToSupport {
    return Intl.message('Write', name: 'writeToSupport', desc: '', args: []);
  }

  /// `Website`
  String get website {
    return Intl.message('Website', name: 'website', desc: '', args: []);
  }

  /// `Email`
  String get email {
    return Intl.message('Email', name: 'email', desc: '', args: []);
  }

  /// `Links`
  String get serviceLinks {
    return Intl.message('Links', name: 'serviceLinks', desc: '', args: []);
  }

  /// `Channel`
  String get serviceChannel {
    return Intl.message('Channel', name: 'serviceChannel', desc: '', args: []);
  }

  /// `Server status`
  String get serverStatus {
    return Intl.message(
      'Server status',
      name: 'serverStatus',
      desc: '',
      args: [],
    );
  }

  /// `Terms of service`
  String get termsOfService {
    return Intl.message(
      'Terms of service',
      name: 'termsOfService',
      desc: '',
      args: [],
    );
  }

  /// `Privacy policy`
  String get privacyPolicy {
    return Intl.message(
      'Privacy policy',
      name: 'privacyPolicy',
      desc: '',
      args: [],
    );
  }

  /// `Thanks for contribution`
  String get thanks {
    return Intl.message(
      'Thanks for contribution',
      name: 'thanks',
      desc: '',
      args: [],
    );
  }

  /// `Gratitude`
  String get gratitude {
    return Intl.message('Gratitude', name: 'gratitude', desc: '', args: []);
  }

  /// `Original Repository`
  String get originalRepository {
    return Intl.message(
      'Original Repository',
      name: 'originalRepository',
      desc: '',
      args: [],
    );
  }

  /// `Open logs folder`
  String get openLogsFolder {
    return Intl.message(
      'Open logs folder',
      name: 'openLogsFolder',
      desc: '',
      args: [],
    );
  }

  /// `Receive Subscription`
  String get receiveSubscriptionTitle {
    return Intl.message(
      'Receive Subscription',
      name: 'receiveSubscriptionTitle',
      desc: '',
      args: [],
    );
  }

  /// `Send HWID`
  String get settingsSendDeviceDataTitle {
    return Intl.message(
      'Send HWID',
      name: 'settingsSendDeviceDataTitle',
      desc: '',
      args: [],
    );
  }

  /// `Send device identifier, app version and device name to your VPN provider’s server`
  String get settingsSendDeviceDataSubtitle {
    return Intl.message(
      'Send device identifier, app version and device name to your VPN provider’s server',
      name: 'settingsSendDeviceDataSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `Subscription expires soon`
  String get subscriptionExpiresSoon {
    return Intl.message(
      'Subscription expires soon',
      name: 'subscriptionExpiresSoon',
      desc: '',
      args: [],
    );
  }

  /// `Your subscription expires in {days} day(s)`
  String subscriptionExpiresInDays(Object days) {
    return Intl.message(
      'Your subscription expires in $days day(s)',
      name: 'subscriptionExpiresInDays',
      desc: '',
      args: [days],
    );
  }

  /// `Your subscription expires today`
  String get subscriptionExpiresToday {
    return Intl.message(
      'Your subscription expires today',
      name: 'subscriptionExpiresToday',
      desc: '',
      args: [],
    );
  }

  /// `Your subscription has expired`
  String get subscriptionExpired {
    return Intl.message(
      'Your subscription has expired',
      name: 'subscriptionExpired',
      desc: '',
      args: [],
    );
  }

  /// `Renew`
  String get renew {
    return Intl.message('Renew', name: 'renew', desc: '', args: []);
  }

  /// `Plans`
  String get plans {
    return Intl.message('Plans', name: 'plans', desc: '', args: []);
  }

  /// `Announcement`
  String get announcement {
    return Intl.message(
      'Announcement',
      name: 'announcement',
      desc: '',
      args: [],
    );
  }

  /// `VPN in the background`
  String get batteryOptimization {
    return Intl.message(
      'VPN in the background',
      name: 'batteryOptimization',
      desc: '',
      args: [],
    );
  }

  /// `The app is exempt from battery optimization.`
  String get batteryExempt {
    return Intl.message(
      'The app is exempt from battery optimization.',
      name: 'batteryExempt',
      desc: '',
      args: [],
    );
  }

  /// `Exempt the VPN from battery optimization. This may increase battery use.`
  String get batteryOptimizationDesc {
    return Intl.message(
      'Exempt the VPN from battery optimization. This may increase battery use.',
      name: 'batteryOptimizationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Autostart`
  String get autoStart {
    return Intl.message('Autostart', name: 'autoStart', desc: '', args: []);
  }

  /// `Allow background autostart so the VPN survives reboots and updates (MIUI/EMUI etc.)`
  String get autoStartDesc {
    return Intl.message(
      'Allow background autostart so the VPN survives reboots and updates (MIUI/EMUI etc.)',
      name: 'autoStartDesc',
      desc: '',
      args: [],
    );
  }

  /// `Open zashboard in the app`
  String get zashboardInApp {
    return Intl.message(
      'Open zashboard in the app',
      name: 'zashboardInApp',
      desc: '',
      args: [],
    );
  }

  /// `Show the control panel in the built-in browser instead of switching to an external one`
  String get zashboardInAppDesc {
    return Intl.message(
      'Show the control panel in the built-in browser instead of switching to an external one',
      name: 'zashboardInAppDesc',
      desc: '',
      args: [],
    );
  }

  /// `Open panel`
  String get openPanel {
    return Intl.message('Open panel', name: 'openPanel', desc: '', args: []);
  }

  /// `Open main window`
  String get openMainWindow {
    return Intl.message(
      'Open main window',
      name: 'openMainWindow',
      desc: '',
      args: [],
    );
  }

  /// `Downloading Zashboard…`
  String get downloadingZashboard {
    return Intl.message(
      'Downloading Zashboard…',
      name: 'downloadingZashboard',
      desc: '',
      args: [],
    );
  }

  /// `Buy more traffic`
  String get buyMoreTraffic {
    return Intl.message(
      'Buy more traffic',
      name: 'buyMoreTraffic',
      desc: '',
      args: [],
    );
  }

  /// `Open on your phone`
  String get openOnPhone {
    return Intl.message(
      'Open on your phone',
      name: 'openOnPhone',
      desc: '',
      args: [],
    );
  }

  /// `Open on TV`
  String get openOnTV {
    return Intl.message('Open on TV', name: 'openOnTV', desc: '', args: []);
  }

  /// `Scan this code with your phone camera to open the link.`
  String get scanLinkWithPhone {
    return Intl.message(
      'Scan this code with your phone camera to open the link.',
      name: 'scanLinkWithPhone',
      desc: '',
      args: [],
    );
  }

  /// `Scan this code with your phone camera. Keep both devices on the same network, then paste your subscription link on the phone.`
  String get scanProfileWithPhone {
    return Intl.message(
      'Scan this code with your phone camera. Keep both devices on the same network, then paste your subscription link on the phone.',
      name: 'scanProfileWithPhone',
      desc: '',
      args: [],
    );
  }

  /// `Receiving profile…`
  String get receivingProfile {
    return Intl.message(
      'Receiving profile…',
      name: 'receivingProfile',
      desc: '',
      args: [],
    );
  }

  /// `Profile added`
  String get profileReceived {
    return Intl.message(
      'Profile added',
      name: 'profileReceived',
      desc: '',
      args: [],
    );
  }

  /// `Could not add the profile`
  String get profileReceiveFailed {
    return Intl.message(
      'Could not add the profile',
      name: 'profileReceiveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Pin window`
  String get pinWindow {
    return Intl.message('Pin window', name: 'pinWindow', desc: '', args: []);
  }

  /// `Unpin window`
  String get unpinWindow {
    return Intl.message(
      'Unpin window',
      name: 'unpinWindow',
      desc: '',
      args: [],
    );
  }

  /// `Minimize window`
  String get minimizeWindow {
    return Intl.message(
      'Minimize window',
      name: 'minimizeWindow',
      desc: '',
      args: [],
    );
  }

  /// `Maximize window`
  String get maximizeWindow {
    return Intl.message(
      'Maximize window',
      name: 'maximizeWindow',
      desc: '',
      args: [],
    );
  }

  /// `Restore window`
  String get restoreWindow {
    return Intl.message(
      'Restore window',
      name: 'restoreWindow',
      desc: '',
      args: [],
    );
  }

  /// `Expand group`
  String get expandProxyGroup {
    return Intl.message(
      'Expand group',
      name: 'expandProxyGroup',
      desc: '',
      args: [],
    );
  }

  /// `Collapse group`
  String get collapseProxyGroup {
    return Intl.message(
      'Collapse group',
      name: 'collapseProxyGroup',
      desc: '',
      args: [],
    );
  }

  /// `Location actions`
  String get locationActions {
    return Intl.message(
      'Location actions',
      name: 'locationActions',
      desc: '',
      args: [],
    );
  }

  /// `All groups`
  String get allProxyGroups {
    return Intl.message(
      'All groups',
      name: 'allProxyGroups',
      desc: '',
      args: [],
    );
  }

  /// `Tabs`
  String get locationTabs {
    return Intl.message('Tabs', name: 'locationTabs', desc: '', args: []);
  }

  /// `Group view`
  String get locationGroupView {
    return Intl.message(
      'Group view',
      name: 'locationGroupView',
      desc: '',
      args: [],
    );
  }

  /// `Grid density`
  String get locationDensity {
    return Intl.message(
      'Grid density',
      name: 'locationDensity',
      desc: '',
      args: [],
    );
  }

  /// `System default`
  String get systemLanguage {
    return Intl.message(
      'System default',
      name: 'systemLanguage',
      desc: '',
      args: [],
    );
  }

  /// `Test this group`
  String get testCurrentGroup {
    return Intl.message(
      'Test this group',
      name: 'testCurrentGroup',
      desc: '',
      args: [],
    );
  }

  /// `Proxy details`
  String get showProxyDetails {
    return Intl.message(
      'Proxy details',
      name: 'showProxyDetails',
      desc: '',
      args: [],
    );
  }

  /// `Show the description or proxy type under the name.`
  String get showProxyDetailsDesc {
    return Intl.message(
      'Show the description or proxy type under the name.',
      name: 'showProxyDetailsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Pinned`
  String get proxyPinned {
    return Intl.message('Pinned', name: 'proxyPinned', desc: '', args: []);
  }

  /// `Resume automatic selection`
  String get proxyRestoreAuto {
    return Intl.message(
      'Resume automatic selection',
      name: 'proxyRestoreAuto',
      desc: '',
      args: [],
    );
  }

  /// `Managed by the group`
  String get proxyGroupReadOnly {
    return Intl.message(
      'Managed by the group',
      name: 'proxyGroupReadOnly',
      desc: '',
      args: [],
    );
  }

  /// `Touch and hold a location to test its latency.`
  String get proxyHoldHint {
    return Intl.message(
      'Touch and hold a location to test its latency.',
      name: 'proxyHoldHint',
      desc: '',
      args: [],
    );
  }

  /// `Reset layout`
  String get proxyLayoutReset {
    return Intl.message(
      'Reset layout',
      name: 'proxyLayoutReset',
      desc: '',
      args: [],
    );
  }

  /// `Shared layout for profiles without a custom layout`
  String get proxySharedLayout {
    return Intl.message(
      'Shared layout for profiles without a custom layout',
      name: 'proxySharedLayout',
      desc: '',
      args: [],
    );
  }

  /// `Test latency for {group}`
  String proxyGroupDelay(Object group) {
    return Intl.message(
      'Test latency for $group',
      name: 'proxyGroupDelay',
      desc: '',
      args: [group],
    );
  }

  /// `Test latency`
  String get testProxyLatency {
    return Intl.message(
      'Test latency',
      name: 'testProxyLatency',
      desc: '',
      args: [],
    );
  }

  /// `Testing latency`
  String get testingProxyLatency {
    return Intl.message(
      'Testing latency',
      name: 'testingProxyLatency',
      desc: '',
      args: [],
    );
  }

  /// `Timeout`
  String get proxyLatencyTimeout {
    return Intl.message(
      'Timeout',
      name: 'proxyLatencyTimeout',
      desc: '',
      args: [],
    );
  }

  /// `TO`
  String get proxyLatencyTimeoutShort {
    return Intl.message(
      'TO',
      name: 'proxyLatencyTimeoutShort',
      desc: '',
      args: [],
    );
  }

  /// `{milliseconds} ms`
  String proxyLatencyValue(int milliseconds) {
    return Intl.message(
      '$milliseconds ms',
      name: 'proxyLatencyValue',
      desc: '',
      args: [milliseconds],
    );
  }

  /// `Close all connections`
  String get closeAllConnections {
    return Intl.message(
      'Close all connections',
      name: 'closeAllConnections',
      desc: '',
      args: [],
    );
  }

  /// `Refresh all sources`
  String get updateAllProviders {
    return Intl.message(
      'Refresh all sources',
      name: 'updateAllProviders',
      desc: '',
      args: [],
    );
  }

  /// `Turn flashlight on`
  String get turnTorchOn {
    return Intl.message(
      'Turn flashlight on',
      name: 'turnTorchOn',
      desc: '',
      args: [],
    );
  }

  /// `Turn flashlight off`
  String get turnTorchOff {
    return Intl.message(
      'Turn flashlight off',
      name: 'turnTorchOff',
      desc: '',
      args: [],
    );
  }

  /// `Choose QR image`
  String get chooseQrImage {
    return Intl.message(
      'Choose QR image',
      name: 'chooseQrImage',
      desc: '',
      args: [],
    );
  }

  /// `Preparing profile`
  String get preparingProfile {
    return Intl.message(
      'Preparing profile',
      name: 'preparingProfile',
      desc: '',
      args: [],
    );
  }

  /// `Could not load the rules or proxies for this profile. Check your connection and try again.`
  String get profileResourcesUnavailable {
    return Intl.message(
      'Could not load the rules or proxies for this profile. Check your connection and try again.',
      name: 'profileResourcesUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Could not add the profile`
  String get profileImportErrorTitle {
    return Intl.message(
      'Could not add the profile',
      name: 'profileImportErrorTitle',
      desc: '',
      args: [],
    );
  }

  /// `The subscription was not found. Check the link and try again.`
  String get profileImportLinkNotFound {
    return Intl.message(
      'The subscription was not found. Check the link and try again.',
      name: 'profileImportLinkNotFound',
      desc: '',
      args: [],
    );
  }

  /// `The server denied access to this subscription. Check that the link is still valid.`
  String get profileImportAccessDenied {
    return Intl.message(
      'The server denied access to this subscription. Check that the link is still valid.',
      name: 'profileImportAccessDenied',
      desc: '',
      args: [],
    );
  }

  /// `Could not reach the subscription server. Check your connection and try again.`
  String get profileImportNetworkError {
    return Intl.message(
      'Could not reach the subscription server. Check your connection and try again.',
      name: 'profileImportNetworkError',
      desc: '',
      args: [],
    );
  }

  /// `The subscription server returned an error. Try again later.`
  String get profileImportServerError {
    return Intl.message(
      'The subscription server returned an error. Try again later.',
      name: 'profileImportServerError',
      desc: '',
      args: [],
    );
  }

  /// `The subscription could not be loaded or applied. Check the link or contact your VPN provider.`
  String get profileImportInvalidResponse {
    return Intl.message(
      'The subscription could not be loaded or applied. Check the link or contact your VPN provider.',
      name: 'profileImportInvalidResponse',
      desc: '',
      args: [],
    );
  }

  /// `Check link`
  String get profileImportCheckLink {
    return Intl.message(
      'Check link',
      name: 'profileImportCheckLink',
      desc: '',
      args: [],
    );
  }

  /// `Server reachable`
  String get webDavReachable {
    return Intl.message(
      'Server reachable',
      name: 'webDavReachable',
      desc: '',
      args: [],
    );
  }

  /// `Server unreachable`
  String get webDavUnreachable {
    return Intl.message(
      'Server unreachable',
      name: 'webDavUnreachable',
      desc: '',
      args: [],
    );
  }

  /// `Choose a location for global mode`
  String get chooseGlobalLocation {
    return Intl.message(
      'Choose a location for global mode',
      name: 'chooseGlobalLocation',
      desc: '',
      args: [],
    );
  }

  /// `Could not confirm the routing mode. Check Locations and try again.`
  String get routingModeFailed {
    return Intl.message(
      'Could not confirm the routing mode. Check Locations and try again.',
      name: 'routingModeFailed',
      desc: '',
      args: [],
    );
  }

  /// `Mode changed. Some connections could not be closed.`
  String get routingModeCloseFailed {
    return Intl.message(
      'Mode changed. Some connections could not be closed.',
      name: 'routingModeCloseFailed',
      desc: '',
      args: [],
    );
  }

  /// `{group} now uses {current} automatically.`
  String locationRemoved(Object group, Object current) {
    return Intl.message(
      '$group now uses $current automatically.',
      name: 'locationRemoved',
      desc: '',
      args: [group, current],
    );
  }

  /// `New locations were automatically selected for some groups.`
  String get locationsRemoved {
    return Intl.message(
      'New locations were automatically selected for some groups.',
      name: 'locationsRemoved',
      desc: '',
      args: [],
    );
  }

  /// `Personal palette`
  String get personalPalette {
    return Intl.message(
      'Personal palette',
      name: 'personalPalette',
      desc: '',
      args: [],
    );
  }

  /// `Use my colors for this subscription, even after updates.`
  String get personalPaletteDesc {
    return Intl.message(
      'Use my colors for this subscription, even after updates.',
      name: 'personalPaletteDesc',
      desc: '',
      args: [],
    );
  }

  /// `Your VPN provider sets the colors.`
  String get providerPaletteDesc {
    return Intl.message(
      'Your VPN provider sets the colors.',
      name: 'providerPaletteDesc',
      desc: '',
      args: [],
    );
  }

  /// `Your VPN provider sets the layout.`
  String get providerLayoutDesc {
    return Intl.message(
      'Your VPN provider sets the layout.',
      name: 'providerLayoutDesc',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, one{{count} year ago} other{{count} years ago}}`
  String yearsAgo(int count) {
    return Intl.plural(
      count,
      one: '$count year ago',
      other: '$count years ago',
      name: 'yearsAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, one{{count} month ago} other{{count} months ago}}`
  String monthsAgo(int count) {
    return Intl.plural(
      count,
      one: '$count month ago',
      other: '$count months ago',
      name: 'monthsAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, one{{count} day ago} other{{count} days ago}}`
  String daysAgo(int count) {
    return Intl.plural(
      count,
      one: '$count day ago',
      other: '$count days ago',
      name: 'daysAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, one{{count} hour ago} other{{count} hours ago}}`
  String hoursAgo(int count) {
    return Intl.plural(
      count,
      one: '$count hour ago',
      other: '$count hours ago',
      name: 'hoursAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, one{{count} minute ago} other{{count} minutes ago}}`
  String minutesAgo(int count) {
    return Intl.plural(
      count,
      one: '$count minute ago',
      other: '$count minutes ago',
      name: 'minutesAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, one{{count} entry} other{{count} entries}}`
  String providerEntries(int count) {
    return Intl.plural(
      count,
      one: '$count entry',
      other: '$count entries',
      name: 'providerEntries',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =0{All caught up} other{{count} unread}}`
  String notifyUnreadCount(int count) {
    return Intl.plural(
      count,
      zero: 'All caught up',
      other: '$count unread',
      name: 'notifyUnreadCount',
      desc: '',
      args: [count],
    );
  }

  /// `Allow notifications for GektusClashX in macOS System Settings.`
  String get notifyMacDenied {
    return Intl.message(
      'Allow notifications for GektusClashX in macOS System Settings.',
      name: 'notifyMacDenied',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, one{{count} new notification} other{{count} new notifications}}`
  String notifySummary(int count) {
    return Intl.plural(
      count,
      one: '$count new notification',
      other: '$count new notifications',
      name: 'notifySummary',
      desc: '',
      args: [count],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'en'),
      Locale.fromSubtags(languageCode: 'ja'),
      Locale.fromSubtags(languageCode: 'ru'),
      Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<AppLocalizations> load(Locale locale) => AppLocalizations.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
