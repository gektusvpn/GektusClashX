// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'en';

  static String m0(error) => "${error}. Show details";

  static String m1(count) =>
      "${Intl.plural(count, one: '${count} day ago', other: '${count} days ago')}";

  static String m2(label) =>
      "Are you sure you want to delete the selected ${label}?";

  static String m3(name) => "Delete profile “${name}”?";

  static String m4(label) =>
      "Are you sure you want to delete the current ${label}?";

  static String m5(label) => "${label} cannot be empty";

  static String m6(label) => "Current ${label} already exists";

  static String m7(count) =>
      "${Intl.plural(count, one: '${count} hour ago', other: '${count} hours ago')}";

  static String m8(group, current) =>
      "${group} now uses ${current} automatically.";

  static String m9(count) =>
      "${Intl.plural(count, one: '${count} minute ago', other: '${count} minutes ago')}";

  static String m10(count) =>
      "${Intl.plural(count, one: '${count} month ago', other: '${count} months ago')}";

  static String m11(count) =>
      "${Intl.plural(count, one: '${count} new notification', other: '${count} new notifications')}";

  static String m12(count) =>
      "${Intl.plural(count, zero: 'All caught up', other: '${count} unread')}";

  static String m13(label) => "No ${label} at the moment";

  static String m14(label) => "${label} must be a number";

  static String m15(label) => "${label} must be between 1024 and 49151";

  static String m16(name) => "Actions for profile ${name}";

  static String m17(count) =>
      "${Intl.plural(count, one: '${count} entry', other: '${count} entries')}";

  static String m18(group) => "Test latency for ${group}";

  static String m19(milliseconds) => "${milliseconds} ms";

  static String m20(count) => "${count} items have been selected";

  static String m21(days) => "${days} d left";

  static String m22(days) => "Your subscription expires in ${days} day(s)";

  static String m23(date) => "Traffic resets ${date}";

  static String m24(total) => "of ${total}";

  static String m25(date) => "Until ${date}";

  static String m26(label) => "${label} must be a url";

  static String m27(days, time) => "${days}d ${time}";

  static String m28(port) =>
      "Could not open local port ${port}. Check whether another app is using it.";

  static String m29(count) =>
      "${Intl.plural(count, one: '${count} year ago', other: '${count} years ago')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("About"),
    "aboutLinks": MessageLookupByLibrary.simpleMessage("Links"),
    "aboutUpdates": MessageLookupByLibrary.simpleMessage("Updates"),
    "accessControl": MessageLookupByLibrary.simpleMessage("Access control"),
    "accessControlAllowDesc": MessageLookupByLibrary.simpleMessage(
      "Only allow selected app to enter VPN",
    ),
    "accessControlDesc": MessageLookupByLibrary.simpleMessage(
      "Choose which apps use the VPN",
    ),
    "accessControlNotAllowDesc": MessageLookupByLibrary.simpleMessage(
      "The selected application will be excluded from VPN",
    ),
    "account": MessageLookupByLibrary.simpleMessage("Account"),
    "action": MessageLookupByLibrary.simpleMessage("Action"),
    "action_mode": MessageLookupByLibrary.simpleMessage("Switch mode"),
    "action_proxy": MessageLookupByLibrary.simpleMessage("System proxy"),
    "action_start": MessageLookupByLibrary.simpleMessage("Start/Stop"),
    "action_tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "action_view": MessageLookupByLibrary.simpleMessage("Show/Hide"),
    "add": MessageLookupByLibrary.simpleMessage("Add"),
    "addFromPhoneSubtitle": MessageLookupByLibrary.simpleMessage(
      "Scan QR code with phone",
    ),
    "addFromPhoneTitle": MessageLookupByLibrary.simpleMessage("Add from Phone"),
    "addProfile": MessageLookupByLibrary.simpleMessage("Add Profile"),
    "addRule": MessageLookupByLibrary.simpleMessage("Add rule"),
    "addedOriginRules": MessageLookupByLibrary.simpleMessage(
      "Attach on the original rules",
    ),
    "address": MessageLookupByLibrary.simpleMessage("Address"),
    "addressHelp": MessageLookupByLibrary.simpleMessage(
      "WebDAV server address",
    ),
    "addressTip": MessageLookupByLibrary.simpleMessage(
      "Please enter a valid WebDAV address",
    ),
    "adminAutoLaunch": MessageLookupByLibrary.simpleMessage(
      "Admin auto launch",
    ),
    "adminAutoLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Boot up by using admin mode",
    ),
    "ago": MessageLookupByLibrary.simpleMessage(" Ago"),
    "agree": MessageLookupByLibrary.simpleMessage("Agree"),
    "allApps": MessageLookupByLibrary.simpleMessage("All apps"),
    "allNews": MessageLookupByLibrary.simpleMessage("All news"),
    "allProxyGroups": MessageLookupByLibrary.simpleMessage("All groups"),
    "allowBypass": MessageLookupByLibrary.simpleMessage(
      "Allow applications to bypass VPN",
    ),
    "allowBypassDesc": MessageLookupByLibrary.simpleMessage(
      "Some apps can bypass VPN when turned on",
    ),
    "allowLan": MessageLookupByLibrary.simpleMessage("AllowLan"),
    "allowLanDesc": MessageLookupByLibrary.simpleMessage(
      "Allow access proxy through the LAN",
    ),
    "announcement": MessageLookupByLibrary.simpleMessage("Announcement"),
    "app": MessageLookupByLibrary.simpleMessage("App"),
    "appAccessControl": MessageLookupByLibrary.simpleMessage(
      "App access control",
    ),
    "appDesc": MessageLookupByLibrary.simpleMessage(
      "Processing app related settings",
    ),
    "appUpdateAssetNotFound": MessageLookupByLibrary.simpleMessage(
      "No APK for this device was found in the GitHub release.",
    ),
    "appUpdateAvailable": MessageLookupByLibrary.simpleMessage(
      "A new version is available:",
    ),
    "appUpdateCheckFailed": MessageLookupByLibrary.simpleMessage(
      "Couldn’t check for updates. Try again.",
    ),
    "appUpdateDownloadError": MessageLookupByLibrary.simpleMessage(
      "Download failed",
    ),
    "appUpdateDownloadFailed": MessageLookupByLibrary.simpleMessage(
      "The update could not be downloaded.",
    ),
    "appUpdateErrorDetails": m0,
    "appUpdateInstallError": MessageLookupByLibrary.simpleMessage(
      "Installation failed",
    ),
    "appUpdateInstallFailed": MessageLookupByLibrary.simpleMessage(
      "The update installer could not be opened.",
    ),
    "appUpdateInstallPermissionDenied": MessageLookupByLibrary.simpleMessage(
      "Permission to install apps from GektusClashX was not granted.",
    ),
    "appUpdateInvalidPackage": MessageLookupByLibrary.simpleMessage(
      "This update cannot be installed over the current build. Reinstall the app once; future updates will then install normally.",
    ),
    "appUpdateLater": MessageLookupByLibrary.simpleMessage("Later"),
    "appUpdateNewVersion": MessageLookupByLibrary.simpleMessage("New version"),
    "appUpdatePromptDescription": MessageLookupByLibrary.simpleMessage(
      "You can keep using the app while the update downloads.",
    ),
    "appUpdatePromptDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "Your browser will open the download for the new version.",
    ),
    "appUpdatePromptTitle": MessageLookupByLibrary.simpleMessage(
      "Update available",
    ),
    "appUpdateReady": MessageLookupByLibrary.simpleMessage(
      "The update is ready to install.",
    ),
    "appUpdateVerificationFailed": MessageLookupByLibrary.simpleMessage(
      "The update integrity could not be verified.",
    ),
    "application": MessageLookupByLibrary.simpleMessage("App settings"),
    "applicationDesc": MessageLookupByLibrary.simpleMessage(
      "Startup, updates, and app behavior",
    ),
    "auto": MessageLookupByLibrary.simpleMessage("Auto"),
    "autoCheckUpdate": MessageLookupByLibrary.simpleMessage(
      "Auto check updates",
    ),
    "autoCheckUpdateDesc": MessageLookupByLibrary.simpleMessage(
      "Auto check for updates when the app starts",
    ),
    "autoCloseConnections": MessageLookupByLibrary.simpleMessage(
      "Auto close connections",
    ),
    "autoCloseConnectionsDesc": MessageLookupByLibrary.simpleMessage(
      "Close existing connections after switching servers, profiles or routing modes",
    ),
    "autoLaunch": MessageLookupByLibrary.simpleMessage("Auto launch"),
    "autoLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Follow the system self startup",
    ),
    "autoRun": MessageLookupByLibrary.simpleMessage("AutoRun"),
    "autoRunDesc": MessageLookupByLibrary.simpleMessage(
      "Auto run when the application is opened",
    ),
    "autoSetSystemDns": MessageLookupByLibrary.simpleMessage(
      "Auto set system DNS",
    ),
    "autoStart": MessageLookupByLibrary.simpleMessage("Autostart"),
    "autoStartDesc": MessageLookupByLibrary.simpleMessage(
      "Allow background autostart so the VPN survives reboots and updates (MIUI/EMUI etc.)",
    ),
    "autoUpdate": MessageLookupByLibrary.simpleMessage("Auto update"),
    "autoUpdateInterval": MessageLookupByLibrary.simpleMessage(
      "Auto update interval (minutes)",
    ),
    "backup": MessageLookupByLibrary.simpleMessage("Backup"),
    "backupAndRecovery": MessageLookupByLibrary.simpleMessage(
      "Backup and Recovery",
    ),
    "backupAndRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "Sync data via WebDAV or file",
    ),
    "backupSuccess": MessageLookupByLibrary.simpleMessage("Backup success"),
    "basicConfig": MessageLookupByLibrary.simpleMessage("Core configuration"),
    "basicConfigDesc": MessageLookupByLibrary.simpleMessage(
      "Override network, DNS, and core settings",
    ),
    "batteryExempt": MessageLookupByLibrary.simpleMessage(
      "The app is exempt from battery optimization.",
    ),
    "batteryOptimization": MessageLookupByLibrary.simpleMessage(
      "VPN in the background",
    ),
    "batteryOptimizationDesc": MessageLookupByLibrary.simpleMessage(
      "Exempt the VPN from battery optimization. This may increase battery use.",
    ),
    "batteryPromptBody": MessageLookupByLibrary.simpleMessage(
      "Allow unrestricted battery use to help keep the VPN connected when the screen is locked. This may increase battery use.",
    ),
    "batteryPromptNever": MessageLookupByLibrary.simpleMessage(
      "Don’t remind me again",
    ),
    "batteryPromptSetup": MessageLookupByLibrary.simpleMessage("Set up"),
    "batteryPromptTitle": MessageLookupByLibrary.simpleMessage(
      "Keep VPN running in the background",
    ),
    "bind": MessageLookupByLibrary.simpleMessage("Bind"),
    "blacklistMode": MessageLookupByLibrary.simpleMessage("Blacklist mode"),
    "blacklistModeDesc": MessageLookupByLibrary.simpleMessage(
      "The selected apps connect directly; all others are routed through the VPN.",
    ),
    "buyMoreTraffic": MessageLookupByLibrary.simpleMessage("Buy more traffic"),
    "bypassDomain": MessageLookupByLibrary.simpleMessage("Bypass domain"),
    "bypassDomainDesc": MessageLookupByLibrary.simpleMessage(
      "Only takes effect when the system proxy is enabled",
    ),
    "byteUnit": MessageLookupByLibrary.simpleMessage("B"),
    "cacheCorrupt": MessageLookupByLibrary.simpleMessage(
      "The cache is corrupt. Do you want to clear it?",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "cancelFilterSystemApp": MessageLookupByLibrary.simpleMessage(
      "Cancel filter system app",
    ),
    "cancelSelectAll": MessageLookupByLibrary.simpleMessage(
      "Cancel select all",
    ),
    "change": MessageLookupByLibrary.simpleMessage("Change"),
    "changeServer": MessageLookupByLibrary.simpleMessage("Change Server"),
    "checkError": MessageLookupByLibrary.simpleMessage("Check error"),
    "checkUpdate": MessageLookupByLibrary.simpleMessage("Check for updates"),
    "checkUpdateError": MessageLookupByLibrary.simpleMessage(
      "No updates available",
    ),
    "checking": MessageLookupByLibrary.simpleMessage("Checking..."),
    "chooseGlobalLocation": MessageLookupByLibrary.simpleMessage(
      "Choose a location for global mode",
    ),
    "chooseQrImage": MessageLookupByLibrary.simpleMessage("Choose QR image"),
    "clearData": MessageLookupByLibrary.simpleMessage("Clear Data"),
    "clearDataTip": MessageLookupByLibrary.simpleMessage(
      "This will delete all app data and restart the application. Are you sure?",
    ),
    "clipboardExport": MessageLookupByLibrary.simpleMessage("Export clipboard"),
    "clipboardImport": MessageLookupByLibrary.simpleMessage("Clipboard import"),
    "closeAllConnections": MessageLookupByLibrary.simpleMessage(
      "Close all connections",
    ),
    "collapseAll": MessageLookupByLibrary.simpleMessage("Collapse all"),
    "collapseNavigationRail": MessageLookupByLibrary.simpleMessage(
      "Collapse menu",
    ),
    "collapseProxyGroup": MessageLookupByLibrary.simpleMessage(
      "Collapse group",
    ),
    "color": MessageLookupByLibrary.simpleMessage("Color"),
    "colorSchemes": MessageLookupByLibrary.simpleMessage("Color schemes"),
    "columns": MessageLookupByLibrary.simpleMessage("Columns"),
    "compatible": MessageLookupByLibrary.simpleMessage("Compatibility mode"),
    "compatibleDesc": MessageLookupByLibrary.simpleMessage(
      "Opening it will lose part of its application ability and gain the support of full amount of Clash.",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("Confirm"),
    "connectionClose": MessageLookupByLibrary.simpleMessage("Close connection"),
    "connectionCloseConfirm": MessageLookupByLibrary.simpleMessage("Close all"),
    "connectionCloseFailed": MessageLookupByLibrary.simpleMessage(
      "Could not close the connection",
    ),
    "connectionCloseWarning": MessageLookupByLibrary.simpleMessage(
      "This can interrupt downloads and calls, including those hidden by filters.",
    ),
    "connectionDestination": MessageLookupByLibrary.simpleMessage(
      "Destination",
    ),
    "connectionDetails": MessageLookupByLibrary.simpleMessage("Connection"),
    "connectionDirect": MessageLookupByLibrary.simpleMessage("Direct"),
    "connectionFilter": MessageLookupByLibrary.simpleMessage(
      "Filter by this value",
    ),
    "connectionGroups": MessageLookupByLibrary.simpleMessage("Proxy groups"),
    "connectionOutbound": MessageLookupByLibrary.simpleMessage("Outbound"),
    "connectionProcess": MessageLookupByLibrary.simpleMessage("Application"),
    "connectionRoute": MessageLookupByLibrary.simpleMessage("Route"),
    "connectionRouteUnknown": MessageLookupByLibrary.simpleMessage(
      "Route unknown",
    ),
    "connectionRule": MessageLookupByLibrary.simpleMessage("Matched rule"),
    "connections": MessageLookupByLibrary.simpleMessage("Connections"),
    "connectionsActive": MessageLookupByLibrary.simpleMessage("Active"),
    "connectionsCloseFailed": MessageLookupByLibrary.simpleMessage(
      "Could not close all connections",
    ),
    "connectionsDesc": MessageLookupByLibrary.simpleMessage(
      "See which apps connect where and how traffic is routed",
    ),
    "connectionsEmpty": MessageLookupByLibrary.simpleMessage(
      "No active connections",
    ),
    "connectionsLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Unable to retrieve connections",
    ),
    "connectionsLog": MessageLookupByLibrary.simpleMessage("Log"),
    "connectionsLogEmpty": MessageLookupByLibrary.simpleMessage(
      "No connections recorded yet",
    ),
    "connectionsNotFound": MessageLookupByLibrary.simpleMessage(
      "No matching connections",
    ),
    "connectivity": MessageLookupByLibrary.simpleMessage("Connectivity："),
    "contactMe": MessageLookupByLibrary.simpleMessage("Contact me"),
    "content": MessageLookupByLibrary.simpleMessage("Content"),
    "contentScheme": MessageLookupByLibrary.simpleMessage("Content"),
    "copy": MessageLookupByLibrary.simpleMessage("Copy"),
    "copyEnvVar": MessageLookupByLibrary.simpleMessage(
      "Copying environment variables",
    ),
    "copyLink": MessageLookupByLibrary.simpleMessage("Copy link"),
    "copySuccess": MessageLookupByLibrary.simpleMessage("Copy success"),
    "core": MessageLookupByLibrary.simpleMessage("Core"),
    "coreCompatibilityMessage": MessageLookupByLibrary.simpleMessage(
      "Update the app to get a new configuration from your subscription.",
    ),
    "coreCompatibilityTitle": MessageLookupByLibrary.simpleMessage(
      "Update the app",
    ),
    "coreCompatibilityUnknown": MessageLookupByLibrary.simpleMessage(
      "Could not check subscription compatibility. Please try again.",
    ),
    "coreInfo": MessageLookupByLibrary.simpleMessage("Core info"),
    "coreStatusRestarting": MessageLookupByLibrary.simpleMessage("Restarting"),
    "coreStatusRunning": MessageLookupByLibrary.simpleMessage("Running"),
    "coreStatusStopped": MessageLookupByLibrary.simpleMessage("Stopped"),
    "coreUpdate": MessageLookupByLibrary.simpleMessage("Core update"),
    "coreUpdateAssetNotFound": MessageLookupByLibrary.simpleMessage(
      "No core build is available for this platform.",
    ),
    "coreUpdateAvailable": MessageLookupByLibrary.simpleMessage(
      "Core update available",
    ),
    "coreUpdateChecking": MessageLookupByLibrary.simpleMessage(
      "Checking for updates...",
    ),
    "coreUpdateDownloading": MessageLookupByLibrary.simpleMessage(
      "Downloading...",
    ),
    "coreUpdateFailed": MessageLookupByLibrary.simpleMessage("Update failed"),
    "coreUpdateSuccess": MessageLookupByLibrary.simpleMessage(
      "Core updated successfully",
    ),
    "country": MessageLookupByLibrary.simpleMessage("Country"),
    "crashTest": MessageLookupByLibrary.simpleMessage("Crash test"),
    "crashlytics": MessageLookupByLibrary.simpleMessage("Crash reports"),
    "crashlyticsDesc": MessageLookupByLibrary.simpleMessage(
      "Automatically upload crash logs via Firebase Crashlytics; no sensitive data is included",
    ),
    "create": MessageLookupByLibrary.simpleMessage("Create"),
    "customLocationsView": MessageLookupByLibrary.simpleMessage(
      "Custom location layout",
    ),
    "customLocationsViewDesc": MessageLookupByLibrary.simpleMessage(
      "Only for this subscription. Saved across updates.",
    ),
    "cut": MessageLookupByLibrary.simpleMessage("Cut"),
    "dark": MessageLookupByLibrary.simpleMessage("Dark"),
    "dashboard": MessageLookupByLibrary.simpleMessage("Dashboard"),
    "day": MessageLookupByLibrary.simpleMessage("day"),
    "days": MessageLookupByLibrary.simpleMessage("days"),
    "daysAgo": m1,
    "daysGenitive": MessageLookupByLibrary.simpleMessage("days"),
    "defaultNameserver": MessageLookupByLibrary.simpleMessage(
      "Default nameserver",
    ),
    "defaultNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "For resolving DNS server",
    ),
    "defaultSort": MessageLookupByLibrary.simpleMessage("Sort by default"),
    "defaultText": MessageLookupByLibrary.simpleMessage("Default"),
    "delay": MessageLookupByLibrary.simpleMessage("Delay"),
    "delaySort": MessageLookupByLibrary.simpleMessage("Sort by delay"),
    "delete": MessageLookupByLibrary.simpleMessage("Delete"),
    "deleteMultipTip": m2,
    "deleteProfileConfirmation": m3,
    "deleteSelectedColor": MessageLookupByLibrary.simpleMessage(
      "Delete selected color",
    ),
    "deleteTip": m4,
    "desc": MessageLookupByLibrary.simpleMessage(
      "An open-source proxy client built on Mihomo.",
    ),
    "detectionTip": MessageLookupByLibrary.simpleMessage(
      "Relying on third-party api is for reference only",
    ),
    "determiningIp": MessageLookupByLibrary.simpleMessage("Determining IP..."),
    "developerMode": MessageLookupByLibrary.simpleMessage("Developer mode"),
    "developerModeEnableTip": MessageLookupByLibrary.simpleMessage(
      "Developer mode is enabled.",
    ),
    "direct": MessageLookupByLibrary.simpleMessage("Direct"),
    "disableVpn": MessageLookupByLibrary.simpleMessage("Disable"),
    "discardChanges": MessageLookupByLibrary.simpleMessage("Discard"),
    "disclaimer": MessageLookupByLibrary.simpleMessage("Disclaimer"),
    "disclaimerDesc": MessageLookupByLibrary.simpleMessage(
      "This software is only used for non-commercial purposes such as learning exchanges and scientific research. It is strictly prohibited to use this software for commercial purposes. Any commercial activity, if any, has nothing to do with this software.",
    ),
    "discoverNewVersion": MessageLookupByLibrary.simpleMessage(
      "Discover the new version",
    ),
    "discovery": MessageLookupByLibrary.simpleMessage(
      "Discovery a new version",
    ),
    "dnsDesc": MessageLookupByLibrary.simpleMessage(
      "Update DNS related settings",
    ),
    "dnsMode": MessageLookupByLibrary.simpleMessage("DNS mode"),
    "doYouWantToPass": MessageLookupByLibrary.simpleMessage(
      "Adding profile from",
    ),
    "domain": MessageLookupByLibrary.simpleMessage("Domain"),
    "download": MessageLookupByLibrary.simpleMessage("Download"),
    "downloadUpdate": MessageLookupByLibrary.simpleMessage("Download update"),
    "downloadingAppUpdate": MessageLookupByLibrary.simpleMessage(
      "Downloading update…",
    ),
    "downloadingZashboard": MessageLookupByLibrary.simpleMessage(
      "Downloading Zashboard…",
    ),
    "edit": MessageLookupByLibrary.simpleMessage("Edit"),
    "editProfile": MessageLookupByLibrary.simpleMessage("Edit profile"),
    "email": MessageLookupByLibrary.simpleMessage("Email"),
    "emptyTip": m5,
    "en": MessageLookupByLibrary.simpleMessage("English"),
    "enableOverride": MessageLookupByLibrary.simpleMessage("Enable override"),
    "enableVpn": MessageLookupByLibrary.simpleMessage("Enable"),
    "entries": MessageLookupByLibrary.simpleMessage(" entries"),
    "errorTitle": MessageLookupByLibrary.simpleMessage("Error"),
    "exclude": MessageLookupByLibrary.simpleMessage("Hidden from recent tasks"),
    "excludeDesc": MessageLookupByLibrary.simpleMessage(
      "When the app is in the background, the app is hidden from the recent task",
    ),
    "excludeFromVpn": MessageLookupByLibrary.simpleMessage("Exclude from VPN"),
    "existsTip": m6,
    "exit": MessageLookupByLibrary.simpleMessage("Exit"),
    "expand": MessageLookupByLibrary.simpleMessage("Standard"),
    "expandAll": MessageLookupByLibrary.simpleMessage("Expand all"),
    "expandNavigationRail": MessageLookupByLibrary.simpleMessage("Expand menu"),
    "expandProxyGroup": MessageLookupByLibrary.simpleMessage("Expand group"),
    "expirationTime": MessageLookupByLibrary.simpleMessage("Expiration time"),
    "expiresOn": MessageLookupByLibrary.simpleMessage("Expires on"),
    "exportFile": MessageLookupByLibrary.simpleMessage("Export file"),
    "exportLogs": MessageLookupByLibrary.simpleMessage("Export logs"),
    "exportSuccess": MessageLookupByLibrary.simpleMessage("Export Success"),
    "expressiveScheme": MessageLookupByLibrary.simpleMessage("Expressive"),
    "externalController": MessageLookupByLibrary.simpleMessage(
      "ExternalController",
    ),
    "externalControllerDesc": MessageLookupByLibrary.simpleMessage(
      "Once enabled, the Clash kernel can be controlled on port 9090",
    ),
    "externalLink": MessageLookupByLibrary.simpleMessage("External link"),
    "externalResources": MessageLookupByLibrary.simpleMessage(
      "External resources",
    ),
    "fakeipFilter": MessageLookupByLibrary.simpleMessage("Fakeip filter"),
    "fakeipRange": MessageLookupByLibrary.simpleMessage("Fakeip range"),
    "fallback": MessageLookupByLibrary.simpleMessage("Fallback"),
    "fallbackDesc": MessageLookupByLibrary.simpleMessage(
      "Generally use offshore DNS",
    ),
    "fallbackFilter": MessageLookupByLibrary.simpleMessage("Fallback filter"),
    "fidelityScheme": MessageLookupByLibrary.simpleMessage("Fidelity"),
    "file": MessageLookupByLibrary.simpleMessage("File"),
    "fileDesc": MessageLookupByLibrary.simpleMessage("Directly upload profile"),
    "fileIsUpdate": MessageLookupByLibrary.simpleMessage(
      "The file has been modified. Do you want to save the changes?",
    ),
    "fileTooLarge": MessageLookupByLibrary.simpleMessage("File is too large"),
    "filterSystemApp": MessageLookupByLibrary.simpleMessage(
      "Filter system app",
    ),
    "findProcessMode": MessageLookupByLibrary.simpleMessage("Find process"),
    "findProcessModeDesc": MessageLookupByLibrary.simpleMessage(
      "There is a certain performance loss after opening",
    ),
    "fontFamily": MessageLookupByLibrary.simpleMessage("FontFamily"),
    "fourColumns": MessageLookupByLibrary.simpleMessage("Four columns"),
    "fruitSaladScheme": MessageLookupByLibrary.simpleMessage("FruitSalad"),
    "general": MessageLookupByLibrary.simpleMessage("General"),
    "generalDesc": MessageLookupByLibrary.simpleMessage(
      "Modify general settings",
    ),
    "geoData": MessageLookupByLibrary.simpleMessage("GeoData"),
    "geodataLoader": MessageLookupByLibrary.simpleMessage(
      "Geo Low Memory Mode",
    ),
    "geodataLoaderDesc": MessageLookupByLibrary.simpleMessage(
      "Enabling will use the Geo low memory loader",
    ),
    "geoipCode": MessageLookupByLibrary.simpleMessage("Geoip code"),
    "getOriginRules": MessageLookupByLibrary.simpleMessage(
      "Get original rules",
    ),
    "gigabyteUnit": MessageLookupByLibrary.simpleMessage("GB"),
    "global": MessageLookupByLibrary.simpleMessage("Global"),
    "globalModeDescription": MessageLookupByLibrary.simpleMessage(
      "All VPN traffic goes through one selected location. Profile rules are ignored.",
    ),
    "go": MessageLookupByLibrary.simpleMessage("Go"),
    "goDownload": MessageLookupByLibrary.simpleMessage("Go to download"),
    "goToSelected": MessageLookupByLibrary.simpleMessage("Go to selected"),
    "gratitude": MessageLookupByLibrary.simpleMessage("Gratitude"),
    "groupIcons": MessageLookupByLibrary.simpleMessage("Group icons"),
    "groupIconsDesc": MessageLookupByLibrary.simpleMessage(
      "Match group names in all profiles",
    ),
    "hasCacheChange": MessageLookupByLibrary.simpleMessage(
      "Do you want to cache the changes?",
    ),
    "hostsDesc": MessageLookupByLibrary.simpleMessage("Add Hosts"),
    "hotkeyConflict": MessageLookupByLibrary.simpleMessage("Hotkey conflict"),
    "hotkeyManagement": MessageLookupByLibrary.simpleMessage(
      "Hotkey Management",
    ),
    "hotkeyManagementDesc": MessageLookupByLibrary.simpleMessage(
      "Use keyboard to control applications",
    ),
    "hour": MessageLookupByLibrary.simpleMessage("hour"),
    "hours": MessageLookupByLibrary.simpleMessage("Hours"),
    "hoursAgo": m7,
    "hoursGenitive": MessageLookupByLibrary.simpleMessage("hours"),
    "hoursPlural": MessageLookupByLibrary.simpleMessage("hours"),
    "hwidDeviceLimitMessage": MessageLookupByLibrary.simpleMessage(
      "This subscription has reached its device limit. Remove an unused device in your account or contact support.",
    ),
    "hwidDeviceLimitTitle": MessageLookupByLibrary.simpleMessage(
      "Device limit reached",
    ),
    "hwidNotSupported": MessageLookupByLibrary.simpleMessage(
      "HWID binding is not supported on this platform.",
    ),
    "icon": MessageLookupByLibrary.simpleMessage("Icon"),
    "iconConfiguration": MessageLookupByLibrary.simpleMessage(
      "Icon configuration",
    ),
    "iconStyle": MessageLookupByLibrary.simpleMessage("Icon style"),
    "import": MessageLookupByLibrary.simpleMessage("Import"),
    "importFile": MessageLookupByLibrary.simpleMessage("Import from file"),
    "importFromURL": MessageLookupByLibrary.simpleMessage("Import from URL"),
    "importUrl": MessageLookupByLibrary.simpleMessage("Import from URL"),
    "includeInVpn": MessageLookupByLibrary.simpleMessage("Include in VPN"),
    "infiniteTime": MessageLookupByLibrary.simpleMessage("Long term effective"),
    "init": MessageLookupByLibrary.simpleMessage("Init"),
    "inputCorrectHotkey": MessageLookupByLibrary.simpleMessage(
      "Please enter the correct hotkey",
    ),
    "install": MessageLookupByLibrary.simpleMessage("Install"),
    "intelligentSelected": MessageLookupByLibrary.simpleMessage(
      "Intelligent selection",
    ),
    "internet": MessageLookupByLibrary.simpleMessage("Internet"),
    "interval": MessageLookupByLibrary.simpleMessage("Interval"),
    "intranetIP": MessageLookupByLibrary.simpleMessage("Intranet IP"),
    "invalidQrMessage": MessageLookupByLibrary.simpleMessage("Invalid QR code"),
    "ipcidr": MessageLookupByLibrary.simpleMessage("Ipcidr"),
    "ipv6Desc": MessageLookupByLibrary.simpleMessage(
      "When turned on it will be able to receive IPv6 traffic",
    ),
    "ipv6InboundDesc": MessageLookupByLibrary.simpleMessage(
      "Allow IPv6 inbound",
    ),
    "ja": MessageLookupByLibrary.simpleMessage("Japanese"),
    "just": MessageLookupByLibrary.simpleMessage("Just"),
    "keepAliveIntervalDesc": MessageLookupByLibrary.simpleMessage(
      "Tcp keep alive interval",
    ),
    "key": MessageLookupByLibrary.simpleMessage("Key"),
    "kilobyteUnit": MessageLookupByLibrary.simpleMessage("KB"),
    "language": MessageLookupByLibrary.simpleMessage("Language"),
    "layout": MessageLookupByLibrary.simpleMessage("Layout"),
    "light": MessageLookupByLibrary.simpleMessage("Light"),
    "list": MessageLookupByLibrary.simpleMessage("List"),
    "listen": MessageLookupByLibrary.simpleMessage("Listen"),
    "local": MessageLookupByLibrary.simpleMessage("Local"),
    "localBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Backup local data to local",
    ),
    "localRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "Recovery data from file",
    ),
    "locationActions": MessageLookupByLibrary.simpleMessage("Location actions"),
    "locationDensity": MessageLookupByLibrary.simpleMessage("Grid density"),
    "locationGroupView": MessageLookupByLibrary.simpleMessage("Group view"),
    "locationRemoved": m8,
    "locationTabs": MessageLookupByLibrary.simpleMessage("Tabs"),
    "locations": MessageLookupByLibrary.simpleMessage("Locations"),
    "locationsRemoved": MessageLookupByLibrary.simpleMessage(
      "New locations were automatically selected for some groups.",
    ),
    "logLevel": MessageLookupByLibrary.simpleMessage("LogLevel"),
    "logcat": MessageLookupByLibrary.simpleMessage("Logcat"),
    "logcatDesc": MessageLookupByLibrary.simpleMessage(
      "Disabling will hide the log entry",
    ),
    "logs": MessageLookupByLibrary.simpleMessage("Logs"),
    "logsDesc": MessageLookupByLibrary.simpleMessage("Log capture records"),
    "logsTest": MessageLookupByLibrary.simpleMessage("Logs test"),
    "loopback": MessageLookupByLibrary.simpleMessage("Loopback unlock tool"),
    "loopbackDesc": MessageLookupByLibrary.simpleMessage(
      "Used for UWP loopback unlocking",
    ),
    "loose": MessageLookupByLibrary.simpleMessage("Loose"),
    "manageProfiles": MessageLookupByLibrary.simpleMessage("Manage"),
    "managedByProvider": MessageLookupByLibrary.simpleMessage(
      "These settings are managed by your VPN provider",
    ),
    "managedByProviderNetwork": MessageLookupByLibrary.simpleMessage(
      "These parameters are managed by your VPN provider",
    ),
    "maximizeWindow": MessageLookupByLibrary.simpleMessage("Maximize window"),
    "megabyteUnit": MessageLookupByLibrary.simpleMessage("MB"),
    "memoryInfo": MessageLookupByLibrary.simpleMessage("Memory info"),
    "messageTest": MessageLookupByLibrary.simpleMessage("Message test"),
    "messageTestTip": MessageLookupByLibrary.simpleMessage(
      "This is a message.",
    ),
    "min": MessageLookupByLibrary.simpleMessage("Min"),
    "minimizeOnExit": MessageLookupByLibrary.simpleMessage("Minimize on exit"),
    "minimizeOnExitDesc": MessageLookupByLibrary.simpleMessage(
      "Modify the default system exit event",
    ),
    "minimizeWindow": MessageLookupByLibrary.simpleMessage("Minimize window"),
    "minutes": MessageLookupByLibrary.simpleMessage("Minutes"),
    "minutesAgo": m9,
    "mixedPort": MessageLookupByLibrary.simpleMessage("Mixed Port"),
    "mode": MessageLookupByLibrary.simpleMessage("Mode"),
    "monochromeScheme": MessageLookupByLibrary.simpleMessage("Monochrome"),
    "months": MessageLookupByLibrary.simpleMessage("Months"),
    "monthsAgo": m10,
    "more": MessageLookupByLibrary.simpleMessage("More"),
    "motionAutomatic": MessageLookupByLibrary.simpleMessage("Automatic"),
    "motionAutomaticDesc": MessageLookupByLibrary.simpleMessage(
      "Reduce motion on low-end devices and when frames frequently lag.",
    ),
    "motionFull": MessageLookupByLibrary.simpleMessage("Full"),
    "motionReduced": MessageLookupByLibrary.simpleMessage("Reduced"),
    "motionTitle": MessageLookupByLibrary.simpleMessage("Animations"),
    "name": MessageLookupByLibrary.simpleMessage("Name"),
    "nameSort": MessageLookupByLibrary.simpleMessage("Sort by name"),
    "nameserver": MessageLookupByLibrary.simpleMessage("Nameserver"),
    "nameserverDesc": MessageLookupByLibrary.simpleMessage(
      "For resolving domain",
    ),
    "nameserverPolicy": MessageLookupByLibrary.simpleMessage(
      "Nameserver policy",
    ),
    "nameserverPolicyDesc": MessageLookupByLibrary.simpleMessage(
      "Specify the corresponding nameserver policy",
    ),
    "network": MessageLookupByLibrary.simpleMessage("Network"),
    "networkDesc": MessageLookupByLibrary.simpleMessage(
      "Modify network-related settings",
    ),
    "networkDetection": MessageLookupByLibrary.simpleMessage("Your IP Address"),
    "networkSpeed": MessageLookupByLibrary.simpleMessage("Network speed"),
    "neutralScheme": MessageLookupByLibrary.simpleMessage("Neutral"),
    "news": MessageLookupByLibrary.simpleMessage("News"),
    "newsCached": MessageLookupByLibrary.simpleMessage(
      "Showing saved news. The feed is temporarily unavailable.",
    ),
    "newsEmpty": MessageLookupByLibrary.simpleMessage("No posts yet"),
    "newsLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Could not load the news. Please try again later.",
    ),
    "newsLoading": MessageLookupByLibrary.simpleMessage("Loading news"),
    "newsOpenFeed": MessageLookupByLibrary.simpleMessage("Open feed"),
    "newsPost": MessageLookupByLibrary.simpleMessage("Post"),
    "newsSource": MessageLookupByLibrary.simpleMessage("Open original"),
    "newsSubscribe": MessageLookupByLibrary.simpleMessage("Subscribe"),
    "noData": MessageLookupByLibrary.simpleMessage("No data"),
    "noHotKey": MessageLookupByLibrary.simpleMessage("No HotKey"),
    "noIcon": MessageLookupByLibrary.simpleMessage("None"),
    "noInfo": MessageLookupByLibrary.simpleMessage("No info"),
    "noMoreInfoDesc": MessageLookupByLibrary.simpleMessage("No more info"),
    "noNetwork": MessageLookupByLibrary.simpleMessage("No network"),
    "noNetworkApp": MessageLookupByLibrary.simpleMessage("No network APP"),
    "noProxy": MessageLookupByLibrary.simpleMessage("No proxy"),
    "noProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Please create a profile or add a valid profile",
    ),
    "noResolve": MessageLookupByLibrary.simpleMessage("No resolve IP"),
    "none": MessageLookupByLibrary.simpleMessage("none"),
    "notSelectedTip": MessageLookupByLibrary.simpleMessage(
      "The current proxy group cannot be selected.",
    ),
    "notifyBackground": MessageLookupByLibrary.simpleMessage(
      "Check in the background when VPN is off",
    ),
    "notifyBanners": MessageLookupByLibrary.simpleMessage("Home banners"),
    "notifyCenter": MessageLookupByLibrary.simpleMessage("Notifications"),
    "notifyCheck": MessageLookupByLibrary.simpleMessage("Check now"),
    "notifyDenied": MessageLookupByLibrary.simpleMessage(
      "Notifications are blocked by Android",
    ),
    "notifyEmpty": MessageLookupByLibrary.simpleMessage("Nothing new yet"),
    "notifyEnabled": MessageLookupByLibrary.simpleMessage(
      "Receive notifications",
    ),
    "notifyHide": MessageLookupByLibrary.simpleMessage("Hide"),
    "notifyHint": MessageLookupByLibrary.simpleMessage(
      "Service news, important messages and updates will appear here.",
    ),
    "notifyLast": MessageLookupByLibrary.simpleMessage("Last successful check"),
    "notifyMacDenied": MessageLookupByLibrary.simpleMessage(
      "Allow notifications for GektusClashX in macOS System Settings.",
    ),
    "notifyMaintenance": MessageLookupByLibrary.simpleMessage(
      "Maintenance and warnings",
    ),
    "notifyNews": MessageLookupByLibrary.simpleMessage("Service news"),
    "notifyPermission": MessageLookupByLibrary.simpleMessage(
      "Android notification settings",
    ),
    "notifyPromo": MessageLookupByLibrary.simpleMessage(
      "Offers and promotions",
    ),
    "notifyRead": MessageLookupByLibrary.simpleMessage("Read"),
    "notifyReadAll": MessageLookupByLibrary.simpleMessage("Mark all as read"),
    "notifySummary": m11,
    "notifySystem": MessageLookupByLibrary.simpleMessage(
      "System notifications",
    ),
    "notifyTypes": MessageLookupByLibrary.simpleMessage("Categories"),
    "notifyUnread": MessageLookupByLibrary.simpleMessage("Unread"),
    "notifyUnreadCount": m12,
    "notifyUpdates": MessageLookupByLibrary.simpleMessage("App updates"),
    "nullProfileDesc": MessageLookupByLibrary.simpleMessage(
      "No profile, Please add a profile",
    ),
    "nullScriptTip": MessageLookupByLibrary.simpleMessage("No scripts"),
    "nullTip": m13,
    "numberTip": m14,
    "oneColumn": MessageLookupByLibrary.simpleMessage("One column"),
    "oneline": MessageLookupByLibrary.simpleMessage("Oneline"),
    "onlyIcon": MessageLookupByLibrary.simpleMessage("Icon"),
    "onlyOtherApps": MessageLookupByLibrary.simpleMessage(
      "Only third-party apps",
    ),
    "onlyStatisticsProxy": MessageLookupByLibrary.simpleMessage(
      "Count only proxy traffic",
    ),
    "onlyStatisticsProxyDesc": MessageLookupByLibrary.simpleMessage(
      "When turned on, only proxy traffic will be counted in statistics",
    ),
    "openLinkFailed": MessageLookupByLibrary.simpleMessage(
      "Could not open the link on this device",
    ),
    "openLogsFolder": MessageLookupByLibrary.simpleMessage("Open logs folder"),
    "openMainWindow": MessageLookupByLibrary.simpleMessage("Open main window"),
    "openOnPhone": MessageLookupByLibrary.simpleMessage("Open on your phone"),
    "openOnTV": MessageLookupByLibrary.simpleMessage("Open on TV"),
    "openPanel": MessageLookupByLibrary.simpleMessage("Open panel"),
    "options": MessageLookupByLibrary.simpleMessage("Options"),
    "originalRepository": MessageLookupByLibrary.simpleMessage(
      "Original Repository",
    ),
    "other": MessageLookupByLibrary.simpleMessage("Other"),
    "otherAddMethods": MessageLookupByLibrary.simpleMessage("Another way"),
    "otherContributors": MessageLookupByLibrary.simpleMessage("Contributors"),
    "outboundMode": MessageLookupByLibrary.simpleMessage("Outbound mode"),
    "override": MessageLookupByLibrary.simpleMessage("Override"),
    "overrideDesc": MessageLookupByLibrary.simpleMessage(
      "Override Proxy related config",
    ),
    "overrideDns": MessageLookupByLibrary.simpleMessage("Override Dns"),
    "overrideDnsDesc": MessageLookupByLibrary.simpleMessage(
      "Turning it on will override the DNS options in the profile",
    ),
    "overrideInvalidTip": MessageLookupByLibrary.simpleMessage(
      "Does not take effect in script mode",
    ),
    "overrideNetworkSettings": MessageLookupByLibrary.simpleMessage(
      "Override network settings",
    ),
    "overrideNetworkSettingsDesc": MessageLookupByLibrary.simpleMessage(
      "Ignore network settings from your VPN provider",
    ),
    "overrideOriginRules": MessageLookupByLibrary.simpleMessage(
      "Override the original rule",
    ),
    "overrideProviderSettings": MessageLookupByLibrary.simpleMessage(
      "Override",
    ),
    "overrideProviderSettingsDesc": MessageLookupByLibrary.simpleMessage(
      "Ignore VPN provider settings and manage manually",
    ),
    "palette": MessageLookupByLibrary.simpleMessage("Palette"),
    "password": MessageLookupByLibrary.simpleMessage("Password"),
    "paste": MessageLookupByLibrary.simpleMessage("Paste"),
    "pasteFromClipboard": MessageLookupByLibrary.simpleMessage("Paste"),
    "personalPalette": MessageLookupByLibrary.simpleMessage("Personal palette"),
    "personalPaletteDesc": MessageLookupByLibrary.simpleMessage(
      "Use my colors for this subscription, even after updates.",
    ),
    "pinWindow": MessageLookupByLibrary.simpleMessage("Pin window"),
    "plans": MessageLookupByLibrary.simpleMessage("Plans"),
    "pleaseBindWebDAV": MessageLookupByLibrary.simpleMessage(
      "Please bind WebDAV",
    ),
    "pleaseEnterScriptName": MessageLookupByLibrary.simpleMessage(
      "Please enter a script name",
    ),
    "pleaseInputAdminPassword": MessageLookupByLibrary.simpleMessage(
      "Please enter the admin password",
    ),
    "pleaseUploadFile": MessageLookupByLibrary.simpleMessage(
      "Please upload file",
    ),
    "pleaseUploadValidQrcode": MessageLookupByLibrary.simpleMessage(
      "Please upload a valid QR code",
    ),
    "port": MessageLookupByLibrary.simpleMessage("Port"),
    "portConflictTip": MessageLookupByLibrary.simpleMessage(
      "Please enter a different port",
    ),
    "portTip": m15,
    "preferH3Desc": MessageLookupByLibrary.simpleMessage(
      "Prioritize the use of DOH\'s http/3",
    ),
    "preparingProfile": MessageLookupByLibrary.simpleMessage(
      "Preparing profile",
    ),
    "pressKeyboard": MessageLookupByLibrary.simpleMessage(
      "Please press the keyboard.",
    ),
    "preview": MessageLookupByLibrary.simpleMessage("Preview"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("Privacy policy"),
    "profile": MessageLookupByLibrary.simpleMessage("Profile"),
    "profileActions": m16,
    "profileAutoUpdateIntervalInvalidValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Please input a valid interval time format",
        ),
    "profileAutoUpdateIntervalNullValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Please enter the auto update interval time",
        ),
    "profileHasUpdate": MessageLookupByLibrary.simpleMessage(
      "The profile has been modified. Do you want to disable auto update?",
    ),
    "profileImportAccessDenied": MessageLookupByLibrary.simpleMessage(
      "The server denied access to this subscription. Check that the link is still valid.",
    ),
    "profileImportCheckLink": MessageLookupByLibrary.simpleMessage(
      "Check link",
    ),
    "profileImportErrorTitle": MessageLookupByLibrary.simpleMessage(
      "Could not add the profile",
    ),
    "profileImportInvalidResponse": MessageLookupByLibrary.simpleMessage(
      "The subscription could not be loaded or applied. Check the link or contact your VPN provider.",
    ),
    "profileImportLinkNotFound": MessageLookupByLibrary.simpleMessage(
      "The subscription was not found. Check the link and try again.",
    ),
    "profileImportNetworkError": MessageLookupByLibrary.simpleMessage(
      "Could not reach the subscription server. Check your connection and try again.",
    ),
    "profileImportServerError": MessageLookupByLibrary.simpleMessage(
      "The subscription server returned an error. Try again later.",
    ),
    "profileNameNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Please input the profile name",
    ),
    "profileOnboardingMessage": MessageLookupByLibrary.simpleMessage(
      "A profile contains the connection settings and locations needed to use the VPN.",
    ),
    "profileOnboardingTitle": MessageLookupByLibrary.simpleMessage(
      "Start with a profile",
    ),
    "profileParseErrorDesc": MessageLookupByLibrary.simpleMessage(
      "profile parse error",
    ),
    "profileReceiveFailed": MessageLookupByLibrary.simpleMessage(
      "Could not add the profile",
    ),
    "profileReceived": MessageLookupByLibrary.simpleMessage("Profile added"),
    "profileResourcesUnavailable": MessageLookupByLibrary.simpleMessage(
      "Could not load the rules or proxies for this profile. Check your connection and try again.",
    ),
    "profileUrlInvalidValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Please input a valid profile URL",
    ),
    "profileUrlNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Please input the profile URL",
    ),
    "profiles": MessageLookupByLibrary.simpleMessage("Profiles"),
    "profilesSort": MessageLookupByLibrary.simpleMessage("Profiles sort"),
    "project": MessageLookupByLibrary.simpleMessage("Project"),
    "providerEntries": m17,
    "providerLayoutDesc": MessageLookupByLibrary.simpleMessage(
      "Your VPN provider sets the layout.",
    ),
    "providerPaletteDesc": MessageLookupByLibrary.simpleMessage(
      "Your VPN provider sets the colors.",
    ),
    "providers": MessageLookupByLibrary.simpleMessage("Sources"),
    "proxies": MessageLookupByLibrary.simpleMessage("Proxies"),
    "proxiesSetting": MessageLookupByLibrary.simpleMessage("Proxies setting"),
    "proxyGroup": MessageLookupByLibrary.simpleMessage("Proxy group"),
    "proxyGroupDelay": m18,
    "proxyGroupReadOnly": MessageLookupByLibrary.simpleMessage(
      "Managed by the group",
    ),
    "proxyHoldHint": MessageLookupByLibrary.simpleMessage(
      "Touch and hold a location to test its latency.",
    ),
    "proxyLatencyTimeout": MessageLookupByLibrary.simpleMessage("Timeout"),
    "proxyLatencyTimeoutShort": MessageLookupByLibrary.simpleMessage("TO"),
    "proxyLatencyValue": m19,
    "proxyLayoutReset": MessageLookupByLibrary.simpleMessage("Reset layout"),
    "proxyNameserver": MessageLookupByLibrary.simpleMessage("Proxy nameserver"),
    "proxyNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Domain for resolving proxy nodes",
    ),
    "proxyPinned": MessageLookupByLibrary.simpleMessage("Pinned"),
    "proxyPort": MessageLookupByLibrary.simpleMessage("ProxyPort"),
    "proxyPortDesc": MessageLookupByLibrary.simpleMessage(
      "Set the Clash listening port",
    ),
    "proxyProviders": MessageLookupByLibrary.simpleMessage("Proxy sources"),
    "proxyRestoreAuto": MessageLookupByLibrary.simpleMessage(
      "Resume automatic selection",
    ),
    "proxySharedLayout": MessageLookupByLibrary.simpleMessage(
      "Shared layout for profiles without a custom layout",
    ),
    "pureBlackMode": MessageLookupByLibrary.simpleMessage("Pure black mode"),
    "qrNotFound": MessageLookupByLibrary.simpleMessage("QR code not found"),
    "qrcode": MessageLookupByLibrary.simpleMessage("QR code"),
    "qrcodeDesc": MessageLookupByLibrary.simpleMessage(
      "Scan QR code to obtain profile",
    ),
    "rainbowScheme": MessageLookupByLibrary.simpleMessage("Rainbow"),
    "readNews": MessageLookupByLibrary.simpleMessage("Read more"),
    "receiveSubscriptionTitle": MessageLookupByLibrary.simpleMessage(
      "Receive Subscription",
    ),
    "receivingProfile": MessageLookupByLibrary.simpleMessage(
      "Receiving profile…",
    ),
    "recovery": MessageLookupByLibrary.simpleMessage("Recovery"),
    "recoveryAll": MessageLookupByLibrary.simpleMessage("Recovery all data"),
    "recoveryProfiles": MessageLookupByLibrary.simpleMessage(
      "Only recovery profiles",
    ),
    "recoveryStrategy": MessageLookupByLibrary.simpleMessage(
      "Recovery strategy",
    ),
    "recoveryStrategy_compatible": MessageLookupByLibrary.simpleMessage(
      "Compatible",
    ),
    "recoveryStrategy_override": MessageLookupByLibrary.simpleMessage(
      "Override",
    ),
    "recoverySuccess": MessageLookupByLibrary.simpleMessage("Recovery success"),
    "redirPort": MessageLookupByLibrary.simpleMessage("Redir Port"),
    "redo": MessageLookupByLibrary.simpleMessage("redo"),
    "reduceMotion": MessageLookupByLibrary.simpleMessage("Reduce motion"),
    "reduceMotionDesc": MessageLookupByLibrary.simpleMessage(
      "Less motion when switching sections, expanding lists and loading",
    ),
    "regExp": MessageLookupByLibrary.simpleMessage("RegExp"),
    "remaining": MessageLookupByLibrary.simpleMessage("Remaining"),
    "remainingPlural": MessageLookupByLibrary.simpleMessage("Remaining"),
    "remainingSingular": MessageLookupByLibrary.simpleMessage("Remaining"),
    "remote": MessageLookupByLibrary.simpleMessage("Remote"),
    "remoteBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Backup local data to WebDAV",
    ),
    "remoteRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "Recovery data from WebDAV",
    ),
    "remove": MessageLookupByLibrary.simpleMessage("Remove"),
    "rename": MessageLookupByLibrary.simpleMessage("Rename"),
    "renew": MessageLookupByLibrary.simpleMessage("Renew"),
    "requests": MessageLookupByLibrary.simpleMessage("Requests"),
    "requestsDesc": MessageLookupByLibrary.simpleMessage(
      "View recently request records",
    ),
    "reset": MessageLookupByLibrary.simpleMessage("Reset"),
    "resetTip": MessageLookupByLibrary.simpleMessage("Make sure to reset"),
    "resources": MessageLookupByLibrary.simpleMessage("Resources"),
    "resourcesDesc": MessageLookupByLibrary.simpleMessage(
      "Manage external resources",
    ),
    "respectRules": MessageLookupByLibrary.simpleMessage("Respect rules"),
    "respectRulesDesc": MessageLookupByLibrary.simpleMessage(
      "DNS connection following rules, need to configure proxy-server-nameserver",
    ),
    "restart": MessageLookupByLibrary.simpleMessage("Restart"),
    "restartCore": MessageLookupByLibrary.simpleMessage("Restart core"),
    "restoreWindow": MessageLookupByLibrary.simpleMessage("Restore window"),
    "retry": MessageLookupByLibrary.simpleMessage("Retry"),
    "routeAddress": MessageLookupByLibrary.simpleMessage("Route address"),
    "routeAddressDesc": MessageLookupByLibrary.simpleMessage(
      "Config listen route address",
    ),
    "routeMode": MessageLookupByLibrary.simpleMessage("Route mode"),
    "routeMode_bypassPrivate": MessageLookupByLibrary.simpleMessage(
      "Bypass private route address",
    ),
    "routeMode_config": MessageLookupByLibrary.simpleMessage("Use config"),
    "routingModeCloseFailed": MessageLookupByLibrary.simpleMessage(
      "Mode changed. Some connections could not be closed.",
    ),
    "routingModeFailed": MessageLookupByLibrary.simpleMessage(
      "Could not confirm the routing mode. Check Locations and try again.",
    ),
    "ru": MessageLookupByLibrary.simpleMessage("Russian"),
    "rule": MessageLookupByLibrary.simpleMessage("By rule"),
    "ruleModeDescription": MessageLookupByLibrary.simpleMessage(
      "Profile rules determine which location handles each connection.",
    ),
    "ruleName": MessageLookupByLibrary.simpleMessage("Rule name"),
    "ruleProviders": MessageLookupByLibrary.simpleMessage("Rule sources"),
    "ruleTarget": MessageLookupByLibrary.simpleMessage("Rule target"),
    "running": MessageLookupByLibrary.simpleMessage("Running"),
    "runtimeConfig": MessageLookupByLibrary.simpleMessage("Runtime config"),
    "runtimeConfigNotAvailable": MessageLookupByLibrary.simpleMessage(
      "Runtime config not available",
    ),
    "save": MessageLookupByLibrary.simpleMessage("Save"),
    "saveChanges": MessageLookupByLibrary.simpleMessage(
      "Do you want to save the changes?",
    ),
    "saveTip": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to save?",
    ),
    "scanLinkWithPhone": MessageLookupByLibrary.simpleMessage(
      "Scan this code with your phone camera to open the link.",
    ),
    "scanProfileWithPhone": MessageLookupByLibrary.simpleMessage(
      "Scan this code with your phone camera. Keep both devices on the same network, then paste your subscription link on the phone.",
    ),
    "script": MessageLookupByLibrary.simpleMessage("Script"),
    "search": MessageLookupByLibrary.simpleMessage("Search"),
    "seconds": MessageLookupByLibrary.simpleMessage("Seconds"),
    "selectAll": MessageLookupByLibrary.simpleMessage("Select all"),
    "selectProfile": MessageLookupByLibrary.simpleMessage("Select Profile"),
    "selected": MessageLookupByLibrary.simpleMessage("Selected"),
    "selectedCountTitle": m20,
    "sendToTv": MessageLookupByLibrary.simpleMessage("Send to TV"),
    "sendToTvTitle": MessageLookupByLibrary.simpleMessage("Send to TV"),
    "sentSuccessfullyMessage": MessageLookupByLibrary.simpleMessage(
      "Sent successfully",
    ),
    "serverStatus": MessageLookupByLibrary.simpleMessage("Server status"),
    "serviceChannel": MessageLookupByLibrary.simpleMessage("Channel"),
    "serviceLinks": MessageLookupByLibrary.simpleMessage("Links"),
    "settings": MessageLookupByLibrary.simpleMessage("Settings"),
    "settingsSendDeviceDataSubtitle": MessageLookupByLibrary.simpleMessage(
      "Send device identifier, app version and device name to your VPN provider’s server",
    ),
    "settingsSendDeviceDataTitle": MessageLookupByLibrary.simpleMessage(
      "Send HWID",
    ),
    "share": MessageLookupByLibrary.simpleMessage("Share"),
    "show": MessageLookupByLibrary.simpleMessage("Show"),
    "showGroupIcons": MessageLookupByLibrary.simpleMessage("Show group icons"),
    "showProxyDetails": MessageLookupByLibrary.simpleMessage("Proxy details"),
    "showProxyDetailsDesc": MessageLookupByLibrary.simpleMessage(
      "Show the description or proxy type under the name.",
    ),
    "shrink": MessageLookupByLibrary.simpleMessage("Shrink"),
    "silentLaunch": MessageLookupByLibrary.simpleMessage("SilentLaunch"),
    "silentLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Start in the background",
    ),
    "size": MessageLookupByLibrary.simpleMessage("Size"),
    "socksPort": MessageLookupByLibrary.simpleMessage("Socks Port"),
    "sort": MessageLookupByLibrary.simpleMessage("Sort"),
    "source": MessageLookupByLibrary.simpleMessage("Source"),
    "sourceIp": MessageLookupByLibrary.simpleMessage("Source IP"),
    "stackMode": MessageLookupByLibrary.simpleMessage("Stack mode"),
    "standard": MessageLookupByLibrary.simpleMessage("Standard"),
    "start": MessageLookupByLibrary.simpleMessage("Start"),
    "startVpn": MessageLookupByLibrary.simpleMessage("Starting VPN..."),
    "status": MessageLookupByLibrary.simpleMessage("Status"),
    "statusDesc": MessageLookupByLibrary.simpleMessage(
      "System DNS will be used when turned off",
    ),
    "stop": MessageLookupByLibrary.simpleMessage("Stop"),
    "stopRailVpn": MessageLookupByLibrary.simpleMessage("Stop"),
    "stopVpn": MessageLookupByLibrary.simpleMessage("Stopping VPN..."),
    "stopped": MessageLookupByLibrary.simpleMessage("Stopped"),
    "style": MessageLookupByLibrary.simpleMessage("Style"),
    "subRule": MessageLookupByLibrary.simpleMessage("Sub rule"),
    "submit": MessageLookupByLibrary.simpleMessage("Submit"),
    "subscription": MessageLookupByLibrary.simpleMessage("Subscription"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage("Active"),
    "subscriptionDaysLeft": m21,
    "subscriptionEndsToday": MessageLookupByLibrary.simpleMessage(
      "Expires today",
    ),
    "subscriptionEternal": MessageLookupByLibrary.simpleMessage(
      "Lifetime Subscription",
    ),
    "subscriptionExpired": MessageLookupByLibrary.simpleMessage(
      "Your subscription has expired",
    ),
    "subscriptionExpiredStatus": MessageLookupByLibrary.simpleMessage(
      "Expired",
    ),
    "subscriptionExpiresInDays": m22,
    "subscriptionExpiresSoon": MessageLookupByLibrary.simpleMessage(
      "Subscription expires soon",
    ),
    "subscriptionExpiresToday": MessageLookupByLibrary.simpleMessage(
      "Your subscription expires today",
    ),
    "subscriptionLifetime": MessageLookupByLibrary.simpleMessage("Lifetime"),
    "subscriptionLinkCopied": MessageLookupByLibrary.simpleMessage(
      "Subscription link copied to clipboard",
    ),
    "subscriptionLinkHint": MessageLookupByLibrary.simpleMessage(
      "Paste the subscription link from your VPN provider.",
    ),
    "subscriptionLinkInvalid": MessageLookupByLibrary.simpleMessage(
      "Enter a valid link starting with https:// or http://.",
    ),
    "subscriptionLinkLabel": MessageLookupByLibrary.simpleMessage(
      "Subscription link",
    ),
    "subscriptionRefillOn": m23,
    "subscriptionRefillToday": MessageLookupByLibrary.simpleMessage(
      "Traffic resets today",
    ),
    "subscriptionRefillTomorrow": MessageLookupByLibrary.simpleMessage(
      "Traffic resets tomorrow",
    ),
    "subscriptionTrafficLimit": m24,
    "subscriptionUnlimited": MessageLookupByLibrary.simpleMessage(
      "Lifetime Subscription",
    ),
    "subscriptionUntil": m25,
    "subscriptionValidity": MessageLookupByLibrary.simpleMessage("Validity"),
    "successTitle": MessageLookupByLibrary.simpleMessage("Success"),
    "support": MessageLookupByLibrary.simpleMessage("Support"),
    "supportMessage": MessageLookupByLibrary.simpleMessage(
      "Have questions? Contact support and we’ll help you find a solution.",
    ),
    "switchProfile": MessageLookupByLibrary.simpleMessage("Switch profile"),
    "sync": MessageLookupByLibrary.simpleMessage("Sync"),
    "system": MessageLookupByLibrary.simpleMessage("System"),
    "systemApp": MessageLookupByLibrary.simpleMessage("System APP"),
    "systemFont": MessageLookupByLibrary.simpleMessage("System font"),
    "systemLanguage": MessageLookupByLibrary.simpleMessage("System default"),
    "systemProxy": MessageLookupByLibrary.simpleMessage("System proxy"),
    "systemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Attach HTTP proxy to VpnService",
    ),
    "tab": MessageLookupByLibrary.simpleMessage("Tab"),
    "tcpConcurrent": MessageLookupByLibrary.simpleMessage("TCP concurrent"),
    "tcpConcurrentDesc": MessageLookupByLibrary.simpleMessage(
      "Enabling it will allow TCP concurrency",
    ),
    "terabyteUnit": MessageLookupByLibrary.simpleMessage("TB"),
    "termsOfService": MessageLookupByLibrary.simpleMessage("Terms of service"),
    "testAllDelay": MessageLookupByLibrary.simpleMessage("Test all groups"),
    "testCurrentGroup": MessageLookupByLibrary.simpleMessage("Test this group"),
    "testProxyLatency": MessageLookupByLibrary.simpleMessage("Test latency"),
    "testUrl": MessageLookupByLibrary.simpleMessage("Test url"),
    "testingProxyLatency": MessageLookupByLibrary.simpleMessage(
      "Testing latency",
    ),
    "textScale": MessageLookupByLibrary.simpleMessage("Text size"),
    "thanks": MessageLookupByLibrary.simpleMessage("Thanks for contribution"),
    "theme": MessageLookupByLibrary.simpleMessage("Theme"),
    "themeColor": MessageLookupByLibrary.simpleMessage("Theme color"),
    "themeDesc": MessageLookupByLibrary.simpleMessage(
      "Set dark mode and adjust colors",
    ),
    "themeMode": MessageLookupByLibrary.simpleMessage("Theme mode"),
    "threeColumns": MessageLookupByLibrary.simpleMessage("Three columns"),
    "tight": MessageLookupByLibrary.simpleMessage("Tight"),
    "time": MessageLookupByLibrary.simpleMessage("Time"),
    "tip": MessageLookupByLibrary.simpleMessage("tip"),
    "toggle": MessageLookupByLibrary.simpleMessage("Toggle"),
    "tonalSpotScheme": MessageLookupByLibrary.simpleMessage("TonalSpot"),
    "tooFrequentOperation": MessageLookupByLibrary.simpleMessage(
      "Please wait 15 seconds before refreshing again",
    ),
    "tools": MessageLookupByLibrary.simpleMessage("Settings"),
    "tproxyPort": MessageLookupByLibrary.simpleMessage("Tproxy Port"),
    "traffic": MessageLookupByLibrary.simpleMessage("Traffic"),
    "trafficExhausted": MessageLookupByLibrary.simpleMessage(
      "Data limit reached",
    ),
    "trafficUnlimited": MessageLookupByLibrary.simpleMessage(
      "Unlimited Traffic",
    ),
    "trafficUsage": MessageLookupByLibrary.simpleMessage("Traffic usage"),
    "tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "tunDesc": MessageLookupByLibrary.simpleMessage(
      "only effective in administrator mode",
    ),
    "turnTorchOff": MessageLookupByLibrary.simpleMessage("Turn flashlight off"),
    "turnTorchOn": MessageLookupByLibrary.simpleMessage("Turn flashlight on"),
    "twoColumns": MessageLookupByLibrary.simpleMessage("Two columns"),
    "unableToUpdateCurrentProfileDesc": MessageLookupByLibrary.simpleMessage(
      "unable to update current profile",
    ),
    "undo": MessageLookupByLibrary.simpleMessage("undo"),
    "unifiedDelay": MessageLookupByLibrary.simpleMessage("Unified delay"),
    "unifiedDelayDesc": MessageLookupByLibrary.simpleMessage(
      "Remove extra delays such as handshaking",
    ),
    "unknown": MessageLookupByLibrary.simpleMessage("Unknown"),
    "unnamed": MessageLookupByLibrary.simpleMessage("Unnamed"),
    "unpinWindow": MessageLookupByLibrary.simpleMessage("Unpin window"),
    "untilDate": MessageLookupByLibrary.simpleMessage("until"),
    "update": MessageLookupByLibrary.simpleMessage("Update"),
    "updateAllGeoData": MessageLookupByLibrary.simpleMessage(
      "Update All Geo Files",
    ),
    "updateAllProviders": MessageLookupByLibrary.simpleMessage(
      "Refresh all sources",
    ),
    "updateChannel": MessageLookupByLibrary.simpleMessage("Update channel"),
    "updateChannelDescription": MessageLookupByLibrary.simpleMessage(
      "Preview new features in early builds that may contain bugs.",
    ),
    "updateChannelStable": MessageLookupByLibrary.simpleMessage("Stable"),
    "updateChannelStableDescription": MessageLookupByLibrary.simpleMessage(
      "No downgrades.",
    ),
    "updateChannelTesting": MessageLookupByLibrary.simpleMessage("Testing"),
    "updated": MessageLookupByLibrary.simpleMessage("Updated"),
    "updatingSubscription": MessageLookupByLibrary.simpleMessage(
      "Updating subscription",
    ),
    "upload": MessageLookupByLibrary.simpleMessage("Upload"),
    "url": MessageLookupByLibrary.simpleMessage("URL"),
    "urlDesc": MessageLookupByLibrary.simpleMessage(
      "Load a profile from a link",
    ),
    "urlTip": m26,
    "useHosts": MessageLookupByLibrary.simpleMessage("Use hosts"),
    "useSystemHosts": MessageLookupByLibrary.simpleMessage("Use system hosts"),
    "value": MessageLookupByLibrary.simpleMessage("Value"),
    "vibrantScheme": MessageLookupByLibrary.simpleMessage("Vibrant"),
    "view": MessageLookupByLibrary.simpleMessage("View"),
    "vpnConnectionTimeWithDays": m27,
    "vpnDesc": MessageLookupByLibrary.simpleMessage(
      "Modify VPN related settings",
    ),
    "vpnEnableDesc": MessageLookupByLibrary.simpleMessage(
      "Auto routes all system traffic through VpnService",
    ),
    "vpnStartConfig": MessageLookupByLibrary.simpleMessage(
      "The core could not load the profile. Check your subscription and try again.",
    ),
    "vpnStartFailed": MessageLookupByLibrary.simpleMessage(
      "Could not start VPN",
    ),
    "vpnStartPort": m28,
    "vpnStartTun": MessageLookupByLibrary.simpleMessage(
      "Could not start the TUN adapter. Check app permissions and TUN settings.",
    ),
    "vpnStartUnavailable": MessageLookupByLibrary.simpleMessage(
      "The core is not responding. Retrying will restart the core.",
    ),
    "vpnSystemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Attach HTTP proxy to VpnService",
    ),
    "vpnTip": MessageLookupByLibrary.simpleMessage(
      "Changes take effect after restarting the VPN",
    ),
    "webDAVConfiguration": MessageLookupByLibrary.simpleMessage(
      "WebDAV configuration",
    ),
    "webDavReachable": MessageLookupByLibrary.simpleMessage("Server reachable"),
    "webDavUnreachable": MessageLookupByLibrary.simpleMessage(
      "Server unreachable",
    ),
    "website": MessageLookupByLibrary.simpleMessage("Website"),
    "whitelistMode": MessageLookupByLibrary.simpleMessage("Whitelist mode"),
    "whitelistModeDesc": MessageLookupByLibrary.simpleMessage(
      "Only the selected apps are routed through the VPN; all others connect directly.",
    ),
    "writeToSupport": MessageLookupByLibrary.simpleMessage("Write"),
    "years": MessageLookupByLibrary.simpleMessage("Years"),
    "yearsAgo": m29,
    "zashboardInApp": MessageLookupByLibrary.simpleMessage(
      "Open zashboard in the app",
    ),
    "zashboardInAppDesc": MessageLookupByLibrary.simpleMessage(
      "Show the control panel in the built-in browser instead of switching to an external one",
    ),
    "zh_CN": MessageLookupByLibrary.simpleMessage("Simplified Chinese"),
  };
}
