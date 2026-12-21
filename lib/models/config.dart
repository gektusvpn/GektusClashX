// ignore_for_file: invalid_annotation_target

import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'models.dart';

part 'generated/config.freezed.dart';
part 'generated/config.g.dart';

const defaultBypassDomain = [
  "*zhihu.com",
  "*zhimg.com",
  "*jd.com",
  "100ime-iat-api.xfyun.cn",
  "*360buyimg.com",
  "localhost",
  "*.local",
  "127.*",
  "10.*",
  "172.16.*",
  "172.17.*",
  "172.18.*",
  "172.19.*",
  "172.2*",
  "172.30.*",
  "172.31.*",
  "192.168.*"
];

const defaultAppSettingProps = AppSettingProps();
const defaultVpnProps = VpnProps();
const defaultNetworkProps = NetworkProps();
const defaultProxiesStyle = ProxiesStyle();
const defaultWindowProps = WindowProps();
const defaultAccessControl = AccessControl();
const defaultThemeProps = ThemeProps();

const List<DashboardWidget> defaultDashboardWidgets = [
  DashboardWidget.announce,
  DashboardWidget.metainfo,
  DashboardWidget.outboundModeV2,
];

List<DashboardWidget> dashboardWidgetsSafeFormJson(
  List<dynamic>? dashboardWidgets,
) {
  try {
    return dashboardWidgets
            ?.map((e) => $enumDecode(_$DashboardWidgetEnumMap, e))
            .toList() ??
        defaultDashboardWidgets;
  } catch (_) {
    return defaultDashboardWidgets;
  }
}

enum AppMotionMode { automatic, full, reduced }

// The previous switch defaulted to true. Only an explicit opt-out is
// distinguishable from that default when importing an older configuration.
Object? _readMotionMode(Map json, String key) =>
    json[key] ?? (json['isAnimateToPage'] == false ? 'reduced' : null);

@freezed
class AppSettingProps with _$AppSettingProps {
  const factory AppSettingProps({
    String? locale,
    @Default(defaultDashboardWidgets)
    @JsonKey(fromJson: dashboardWidgetsSafeFormJson)
    List<DashboardWidget> dashboardWidgets,
    @Default(false) bool onlyStatisticsProxy,
    @Default(false) bool autoLaunch,
    @Default(false) bool silentLaunch,
    @Default(false) bool autoRun,
    @Default(false) bool openLogs,
    @Default(true) bool closeConnections,
    @Default(defaultTestUrl) String testUrl,
    @Default(AppMotionMode.automatic)
    @JsonKey(
        readValue: _readMotionMode, unknownEnumValue: AppMotionMode.automatic)
    AppMotionMode motionMode,
    @Default(false) bool autoCheckUpdate,
    @Default(AppUpdateChannel.stable)
    @JsonKey(unknownEnumValue: AppUpdateChannel.stable)
    AppUpdateChannel updateChannel,
    @Default(false) bool showLabel,
    @Default(false) bool disclaimerAccepted,
    @Default(false) bool minimizeOnExit,
    @Default(false) bool hidden,
    @Default(false) bool developerMode,
    @Default(true) bool crashlytics,
    @Default(true) bool zashboardInApp,
    @Default(false) bool overrideProviderSettings,
    @Default(false) bool overrideNetworkSettings,
    @Default(RecoveryStrategy.compatible) RecoveryStrategy recoveryStrategy,
  }) = _AppSettingProps;

  factory AppSettingProps.fromJson(Map<String, Object?> json) =>
      _$AppSettingPropsFromJson(json);

  factory AppSettingProps.safeFromJson(Map<String, Object?>? json) =>
      json == null ? defaultAppSettingProps : AppSettingProps.fromJson(json);
}

@freezed
class AccessControl with _$AccessControl {
  const factory AccessControl({
    @Default(false) bool enable,
    @Default(AccessControlMode.rejectSelected) AccessControlMode mode,
    @Default([]) List<String> acceptList,
    @Default([]) List<String> rejectList,
    @Default(AccessSortType.none) AccessSortType sort,
    @Default(true) bool isFilterSystemApp,
    @Default(true) bool isFilterNonInternetApp,
  }) = _AccessControl;

  factory AccessControl.fromJson(Map<String, Object?> json) =>
      _$AccessControlFromJson(json);
}

extension AccessControlExt on AccessControl {
  bool sameRoutingAs(AccessControl other) {
    if (enable != other.enable) return false;
    if (!enable) return true;
    if (mode != other.mode) return false;
    final packages = currentList.toSet();
    final otherPackages = other.currentList.toSet();
    return packages.length == otherPackages.length &&
        packages.containsAll(otherPackages);
  }

  List<String> get currentList => switch (mode) {
        AccessControlMode.acceptSelected => acceptList,
        AccessControlMode.rejectSelected => rejectList,
      };
}

@freezed
class WindowProps with _$WindowProps {
  const factory WindowProps({
    @Default(defaultWindowWidth) double width,
    @Default(defaultWindowHeight) double height,
    double? top,
    double? left,
    double? positionScale,
  }) = _WindowProps;

  factory WindowProps.fromJson(Object? json) =>
      _$WindowPropsFromJson(_sanitizeWindowProps(json));
}

Map<String, dynamic> _sanitizeWindowProps(Object? json) {
  final data = json is Map ? json : const {};
  double? number(String key, {bool positive = false}) {
    final value = data[key];
    return value is num && value.isFinite && (!positive || value > 0)
        ? value.toDouble()
        : null;
  }

  return {
    'width': number('width', positive: true) ?? defaultWindowWidth,
    'height': number('height', positive: true) ?? defaultWindowHeight,
    'left': number('left'),
    'top': number('top'),
    'positionScale': number('positionScale', positive: true)
  };
}

@freezed
class VpnProps with _$VpnProps {
  const factory VpnProps({
    @Default(true) bool enable,
    @Default(false) bool systemProxy,
    @Default(true) bool ipv6,
    @Default(false) bool allowBypass,
    @Default(defaultAccessControl) AccessControl accessControl,
  }) = _VpnProps;

  factory VpnProps.fromJson(Map<String, Object?> json) =>
      _$VpnPropsFromJson(json);
}

@freezed
class NetworkProps with _$NetworkProps {
  const factory NetworkProps({
    @Default(false) bool systemProxy,
    @Default(defaultBypassDomain) List<String> bypassDomain,
    @Default(RouteMode.config) RouteMode routeMode,
    @Default(true) bool autoSetSystemDns,
  }) = _NetworkProps;

  factory NetworkProps.fromJson(Map<String, Object?>? json) =>
      json == null ? const NetworkProps() : _$NetworkPropsFromJson(json);
}

@freezed
class ProxiesStyle with _$ProxiesStyle {
  const factory ProxiesStyle({
    @Default(ProxiesType.list) ProxiesType type,
    @Default(ProxiesSortType.none) ProxiesSortType sortType,
    @Default(ProxiesLayout.standard) ProxiesLayout layout,
    @JsonKey(unknownEnumValue: ProxiesIconStyle.icon)
    @Default(ProxiesIconStyle.icon)
    ProxiesIconStyle iconStyle,
    @Default(ProxyCardType.expand) ProxyCardType cardType,
    // Restore the original multi-line format after details have been hidden.
    @JsonKey(includeIfNull: false, unknownEnumValue: ProxyCardType.min)
    ProxyCardType? cardTypeWithDetails,
    @Default({}) Map<String, String> iconMap,
  }) = _ProxiesStyle;

  factory ProxiesStyle.fromJson(Map<String, Object?>? json) =>
      json == null ? defaultProxiesStyle : _$ProxiesStyleFromJson(json);
}

@freezed
class TextScale with _$TextScale {
  const factory TextScale({
    @Default(false) enable,
    @Default(1.0) scale,
  }) = _TextScale;

  factory TextScale.fromJson(Map<String, Object?> json) =>
      _$TextScaleFromJson(json);
}

@freezed
class ThemeProps with _$ThemeProps {
  const factory ThemeProps({
    @Default(defaultPrimaryColor) int? primaryColor,
    @Default(defaultPrimaryColors) List<int> primaryColors,
    @Default(ThemeMode.system) ThemeMode themeMode,
    @Default(DynamicSchemeVariant.tonalSpot) DynamicSchemeVariant schemeVariant,
    @Default(false) bool pureBlack,
    @Default(TextScale()) TextScale textScale,
  }) = _ThemeProps;

  factory ThemeProps.fromJson(Map<String, Object?> json) =>
      // Explicit null follows the system accent. A missing key is a legacy
      // configuration and uses the normal default from the generated reader.
      json.containsKey('primaryColor') && json['primaryColor'] == null
          ? _$ThemePropsFromJson(json).copyWith(primaryColor: null)
          : _$ThemePropsFromJson(json);

  factory ThemeProps.safeFromJson(Map<String, Object?>? json) {
    if (json == null) {
      return defaultThemeProps;
    }
    try {
      return ThemeProps.fromJson(json);
    } catch (_) {
      return defaultThemeProps;
    }
  }
}

@freezed
class ScriptProps with _$ScriptProps {
  const factory ScriptProps({
    String? currentId,
    @Default([]) List<Script> scripts,
  }) = _ScriptProps;

  factory ScriptProps.fromJson(Map<String, Object?> json) =>
      _$ScriptPropsFromJson(json);
}

extension ScriptPropsExt on ScriptProps {
  String? get realId {
    final index = scripts.indexWhere((script) => script.id == currentId);
    if (index != -1) {
      return currentId;
    }
    return null;
  }

  Script? get currentScript {
    final index = scripts.indexWhere((script) => script.id == currentId);
    if (index != -1) {
      return scripts[index];
    }
    return null;
  }
}

@freezed
class Config with _$Config {
  const factory Config({
    @JsonKey(fromJson: AppSettingProps.safeFromJson)
    @Default(defaultAppSettingProps)
    AppSettingProps appSetting,
    @Default([]) List<Profile> profiles,
    @Default([]) List<HotKeyAction> hotKeyActions,
    String? currentProfileId,
    @Default(false) bool overrideDns,
    DAV? dav,
    @Default(defaultNetworkProps) NetworkProps networkProps,
    @Default(defaultVpnProps) VpnProps vpnProps,
    @JsonKey(fromJson: ThemeProps.safeFromJson) required ThemeProps themeProps,
    @Default(defaultProxiesStyle) ProxiesStyle proxiesStyle,
    @JsonKey(fromJson: WindowProps.fromJson)
    @Default(defaultWindowProps)
    WindowProps windowProps,
    @Default(defaultClashConfig) ClashConfig patchClashConfig,
    @Default(ScriptProps()) ScriptProps scriptProps,
  }) = _Config;

  factory Config.fromJson(Map<String, Object?> json) => _$ConfigFromJson(json);

  factory Config.compatibleFromJson(Map<String, Object?> json) {
    try {
      final accessControlMap = json["accessControl"];
      final isAccessControl = json["isAccessControl"];
      if (accessControlMap != null) {
        (accessControlMap as Map)["enable"] = isAccessControl;
        if (json["vpnProps"] != null) {
          (json["vpnProps"]! as Map)["accessControl"] = accessControlMap;
        }
      }

      // Migration: Replace deprecated "standard" iconStyle with "icon"
      final proxiesStyle = json["proxiesStyle"];
      if (proxiesStyle is Map) {
        if (proxiesStyle["iconStyle"] == "standard") {
          proxiesStyle["iconStyle"] = "icon";
        }
      }

      // Migration: strip removed fields from profiles
      final profiles = json["profiles"];
      if (profiles is List) {
        for (final p in profiles) {
          if (p is Map) {
            p.remove("updateMethod");
          }
        }
      }
    } catch (_) {}
    return Config.fromJson(json);
  }
}

extension ConfigExt on Config {
  // Startup and background isolates may not have a Riverpod container yet.
  AppSettingProps get effectiveAppSetting =>
      currentProfile?.subscriptionHeaders.managedSettings.applyTo(appSetting) ??
      appSetting;

  Profile? get currentProfile => profiles.getProfile(currentProfileId);
}
