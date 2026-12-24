// ignore_for_file: invalid_annotation_target
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/notify/source.dart';
import 'package:gektusclashx/utils/device_info_service.dart';

import '../common/profile_candidate.dart';
import 'clash_config.dart';
import 'config.dart';

part 'generated/profile.freezed.dart';
part 'generated/profile.g.dart';

typedef SelectedMap = Map<String, String>;

@freezed
class SubscriptionInfo with _$SubscriptionInfo {
  const factory SubscriptionInfo({
    @Default(0) int upload,
    @Default(0) int download,
    @Default(0) int total,
    @Default(0) int expire,
  }) = _SubscriptionInfo;

  factory SubscriptionInfo.fromJson(Map<String, Object?> json) =>
      _$SubscriptionInfoFromJson(json);

  factory SubscriptionInfo.formHString(String? info) {
    if (info == null) return const SubscriptionInfo();
    final list = info.split(";");
    final map = <String, int?>{};
    for (final i in list) {
      final keyValue = i.trim().split("=");
      if (keyValue.length < 2) continue;
      map[keyValue[0]] = int.tryParse(keyValue[1]);
    }
    return SubscriptionInfo(
      upload: map["upload"] ?? 0,
      download: map["download"] ?? 0,
      total: map["total"] ?? 0,
      expire: map["expire"] ?? 0,
    );
  }
}

@freezed
class Profile with _$Profile {
  const factory Profile({
    required String id,
    String? label,
    String? currentGroupName,
    @Default("") String url,
    DateTime? lastUpdateDate,
    required Duration autoUpdateDuration,
    SubscriptionInfo? subscriptionInfo,
    @Default(true) bool autoUpdate,
    @Default({}) SelectedMap selectedMap,
    ProxiesStyle? proxiesViewOverride,
    // Previously saved overrides were always enabled.
    @Default(true) bool useProxiesViewOverride,
    @Default(false) bool usePersonalPalette,
    @Default({}) Set<String> unfoldSet,
    @Default(OverrideData()) OverrideData overrideData,
    @JsonKey(includeToJson: false, includeFromJson: false)
    @Default(false)
    bool isUpdating,
    @Default({}) Map<String, String> providerHeaders,
  }) = _Profile;

  factory Profile.fromJson(Map<String, Object?> json) =>
      _$ProfileFromJson(json);

  factory Profile.normal({
    String? label,
    String url = '',
  }) =>
      Profile(
        label: label,
        url: url,
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        autoUpdateDuration: defaultUpdateDuration,
      );
}

@freezed
class OverrideData with _$OverrideData {
  const factory OverrideData({
    @Default(false) bool enable,
    @Default(OverrideRule()) OverrideRule rule,
  }) = _OverrideData;

  factory OverrideData.fromJson(Map<String, Object?> json) =>
      _$OverrideDataFromJson(json);
}

extension OverrideDataExt on OverrideData {
  List<String> get runningRule {
    if (!enable) {
      return [];
    }
    return rule.rules.map((item) => item.value).toList();
  }
}

@freezed
class OverrideRule with _$OverrideRule {
  const factory OverrideRule({
    @Default(OverrideRuleType.added) OverrideRuleType type,
    @Default([]) List<Rule> overrideRules,
    @Default([]) List<Rule> addedRules,
  }) = _OverrideRule;

  factory OverrideRule.fromJson(Map<String, Object?> json) =>
      _$OverrideRuleFromJson(json);
}

extension OverrideRuleExt on OverrideRule {
  List<Rule> get rules => switch (type == OverrideRuleType.override) {
        true => overrideRules,
        false => addedRules,
      };

  OverrideRule updateRules(List<Rule> Function(List<Rule> rules) builder) {
    if (type == OverrideRuleType.added) {
      return copyWith(addedRules: builder(addedRules));
    }
    return copyWith(overrideRules: builder(overrideRules));
  }
}

extension ProfilesExt on List<Profile> {
  Profile? getProfile(String? profileId) {
    final index = indexWhere((profile) => profile.id == profileId);
    return index == -1 ? null : this[index];
  }
}

extension ProfileExtension on Profile {
  SubscriptionHeaders get subscriptionHeaders =>
      SubscriptionHeaders(providerHeaders);
  String? get serviceName => subscriptionHeaders.serviceName;

  DateTime? get trafficRefillDate {
    final seconds = int.tryParse(
      providerHeaders['subscription-refill-date']?.trim() ?? '',
      radix: 10,
    );
    if (seconds == null || seconds <= 0 || seconds > 8640000000000) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }

  ProfileType get type =>
      url.isEmpty == true ? ProfileType.file : ProfileType.url;

  bool get showRuntimeConfig => subscriptionHeaders.showConfig;

  ProxiesStyle? get activeLocationsView =>
      useProxiesViewOverride ? proxiesViewOverride : null;

  String? get managedLocationsView {
    final view = providerHeaders['gektusclashx-view']?.trim();
    if (subscriptionHeaders.apply != SubscriptionApply.managed ||
        view == null ||
        view.isEmpty) {
      return null;
    }
    return view;
  }

  bool get realAutoUpdate => url.isEmpty == true ? false : autoUpdate;

  Future<Profile?> checkAndUpdate() async {
    final isExists = await check();
    if (!isExists && url.isNotEmpty && realAutoUpdate) {
      return update();
    }
    return null;
  }

  Future<bool> check() async {
    final profilePath = await appPath.getProfilePath(id);
    return File(profilePath).exists();
  }

  Future<File> getFile() async {
    final path = await appPath.getProfilePath(id);
    final file = File(path);
    final isExists = await file.exists();
    if (!isExists) {
      await file.create(recursive: true);
    }
    return file;
  }

  Future<int> get profileLastModified async {
    final file = await getFile();
    return (await file.lastModified()).microsecondsSinceEpoch;
  }

  Future<Profile> update({bool shouldSendHeaders = true}) async {
    final candidate = await download(shouldSendHeaders: shouldSendHeaders);
    return candidate.profile.saveFile(candidate.bytes);
  }

  Future<({Profile profile, Uint8List bytes})> download({
    bool shouldSendHeaders = true,
  }) async {
    final headers = <String, dynamic>{};

    if (shouldSendHeaders) {
      final deviceInfoService = DeviceInfoService();
      final details = await deviceInfoService.getDeviceDetails();

      if (details.hwid != null) headers['x-hwid'] = details.hwid;
      if (details.os != null) headers['x-device-os'] = details.os;
      if (details.osVersion != null) headers['x-ver-os'] = details.osVersion;
      if (details.model != null) headers['x-device-model'] = details.model;
    }

    final fetchResult = await fetchSubscriptionWithFallback(
      primaryUrl: url,
      fallbackDomain: this.providerHeaders['gektusclashx-fallback'],
      fetch: (requestUrl) async {
        final response =
            await fetchSubscriptionResponse(() => request.getFileResponseForUrl(
                  requestUrl,
                  headers: headers.isNotEmpty ? headers : null,
                  githubProxyBase: subscriptionHeaders.githubProxy ?? '',
                ));
        await ensureCoreCompatibility(
          response.headers.value(minCoreVersionHeader),
          readVersion: () => clashCore.getCoreVersion(),
          supportUrl: coreCompatibilitySupportTarget({
            'support-url': response.headers.value('support-url') ?? '',
            'support-email': response.headers.value('support-email') ?? '',
          }),
        );
        return response;
      },
    );
    final response = fetchResult.value;

    if (fetchResult.usedFallback) {
      commonPrint.log('Primary subscription request failed; fallback used');
    }

    final disposition = response.headers.value("content-disposition");
    final userinfo = response.headers.value('subscription-userinfo');

    final responseData = response.data;
    if (responseData == null) {
      throw Exception("Failed to get profile data from response.");
    }

    final providerHeaders = <String, String>{};

    final headersToCollect = [
      'announce',
      'profile-logo',
      'support-email',
      'support-url',
      'subscription-refill-date',
      'profile-update-interval',
      'x-hwid-max-devices-reached',
      'x-hwid-not-supported',
    ];

    for (final headerName in headersToCollect) {
      final value = response.headers.value(headerName);
      if (value != null && value.isNotEmpty) {
        providerHeaders[headerName] = value;
      }
    }

    response.headers.forEach((name, values) {
      final key = name.toLowerCase();
      if (key.startsWith('gektusclashx-') &&
          !SubscriptionHeaders.retired.contains(key) &&
          values.isNotEmpty) {
        providerHeaders[key] = values.first;
      }
    });

    final feed = providerHeaders[NotifySources.header];
    final origin = response.extra['verifiedOrigin'];
    if (feed != null &&
        origin is String &&
        response.headers[NotifySources.header]?.length == 1 &&
        NotifySources.configured.matches(origin, feed) &&
        NotifySources.configured.matches(url, feed)) {
      providerHeaders[NotifySources.verified] = feed;
    }

    final minimum =
        normalizeMinCoreVersion(providerHeaders[minCoreVersionHeader]);
    providerHeaders.remove(minCoreVersionHeader);
    if (minimum != null) providerHeaders[minCoreVersionHeader] = minimum;

    // A fallback response may omit the header that originally led to it. Keep
    // that working address for the next primary outage without changing the
    // profile's primary URL. A successful primary response still replaces the
    // provider-header map and can therefore remove or change the fallback.
    if (fetchResult.usedFallback) {
      providerHeaders.putIfAbsent(
        'gektusclashx-fallback',
        () => fetchResult.fallbackDomain!,
      );
    }

    Duration? durationFromHeader;
    final updateIntervalHeader = providerHeaders['profile-update-interval'];
    if (updateIntervalHeader != null) {
      final hours = int.tryParse(updateIntervalHeader);
      if (hours != null && hours > 0) {
        durationFromHeader = Duration(hours: hours);
      }
    }

    String updatedUrl = url;
    final newDomain = SubscriptionHeaders(providerHeaders).newDomain;
    if (newDomain != null && newDomain.isNotEmpty) {
      final currentUri = Uri.tryParse(url);
      if (currentUri != null && currentUri.host != newDomain) {
        updatedUrl = currentUri.replace(host: newDomain).toString();
      }
    }

    return (
      profile: copyWith(
        url: updatedUrl,
        label: label ?? utils.getFileNameForDisposition(disposition) ?? id,
        subscriptionInfo: SubscriptionInfo.formHString(userinfo),
        autoUpdateDuration: durationFromHeader ?? autoUpdateDuration,
        providerHeaders: providerHeaders,
        lastUpdateDate: DateTime.now(),
      ),
      bytes: responseData
    );
  }

  Future<Profile> saveFile(Uint8List bytes) async {
    final message = await clashCore.validateConfig(utf8.decode(bytes));
    if (message.isNotEmpty) {
      throw message;
    }
    final file = File(await appPath.getProfilePath(id));
    await replaceProfileBytes(file, bytes);
    return copyWith(lastUpdateDate: DateTime.now());
  }

  Future<Profile> saveFileWithString(String value) =>
      saveFile(utf8.encode(value));
}
