import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/clash/interface.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/diagnostics.dart';
import 'package:gektusclashx/common/process_icon.dart';
import 'package:gektusclashx/common/proxy_snapshot.dart';
import 'package:gektusclashx/common/startup_diagnostics.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/models/proxy_switch.dart';
import 'package:gektusclashx/state.dart';
import 'package:path/path.dart';

class ClashCore {
  factory ClashCore() {
    _instance ??= ClashCore._internal();
    return _instance!;
  }

  ClashCore._internal();
  static ClashCore? _instance;
  late ClashHandlerInterface clashInterface =
      Platform.isAndroid ? clashLib! : clashService!;

  Future<void> restartDesktopProcess() async {
    if (system.isDesktop) await clashInterface.reStart();
  }

  Future<bool> preload() => clashInterface.preload();

  static Future<void> initGeo() async {
    final homePath = await appPath.homeDirPath;
    final homeDir = Directory(homePath);
    final isExists = await homeDir.exists();
    if (!isExists) {
      await homeDir.create(recursive: true);
    }
    const geoFileNameList = [
      mmdbFileName,
      geoIpFileName,
      geoSiteFileName,
      asnFileName,
    ];
    try {
      for (final geoFileName in geoFileNameList) {
        final geoFile = File(
          join(homePath, geoFileName),
        );
        final isExists = await geoFile.exists();
        if (isExists) {
          continue;
        }
        final data = await rootBundle.load('assets/data/$geoFileName');
        final List<int> bytes = data.buffer.asUint8List();
        await geoFile.writeAsBytes(bytes, flush: true);
      }
    } catch (e) {
      exit(0);
    }
  }

  Future<bool> init() async {
    await initGeo();
    if (globalState.config.appSetting.openLogs) {
      clashCore.startLog();
    } else {
      clashCore.stopLog();
    }
    final homeDirPath = await appPath.homeDirPath;
    return clashInterface.init(
      InitParams(
        homeDir: homeDirPath,
        version: globalState.appState.version,
      ),
    );
  }

  Future<bool> setState(CoreState state) => clashInterface.setState(state);

  Future<bool> setUiActive(bool active) => clashInterface.setUiActive(active);

  Future<void> shutdown() async {
    await clashInterface.shutdown();
  }

  FutureOr<bool> get isInit => clashInterface.isInit;

  FutureOr<String> validateConfig(String data) =>
      clashInterface.validateConfig(data);

  Future<String> updateConfig(UpdateParams updateParams) =>
      clashInterface.updateConfig(updateParams);

  Future<String> setupConfig(SetupParams setupParams,
          {String? operationId, String? snapshotKey}) =>
      clashInterface.setupConfig(setupParams,
          operationId: operationId, snapshotKey: snapshotKey);

  Future<String> getAppliedSetup({String? profileId}) =>
      clashInterface.getAppliedSetup(profileId: profileId);

  Future<void> cancelSetup(String operationId) =>
      clashInterface.cancelSetup(operationId);

  final _probes = ProbeDiagnostics();

  Future<({String? snapshot, List<Group>? groups, bool needsGlobalChoice})>
      getProxiesGroups({
    required String? snapshot,
  }) async {
    final reply = await clashInterface.getProxies(snapshot: snapshot);
    final summary = _probes.update(reply['probes']);
    if (summary != null) commonPrint.log(summary);
    final decoded = decodeProxyListReply(reply, snapshot, _buildProxyGroups);
    return (
      snapshot: decoded.snapshot,
      groups: decoded.groups,
      needsGlobalChoice:
          reply['proxies']?['GLOBAL']?['requires-choice'] == true,
    );
  }

  List<Group> _buildProxyGroups(Map proxies) {
    bool isGroup(dynamic name) =>
        GroupTypeExtension.valueList.contains((proxies[name] ?? {})['type']);
    // Groups reachable through GLOBAL.all, keeping GLOBAL's own ordering.
    final fromGlobal =
        (((proxies[UsedProxy.GLOBAL.name] ?? {})["all"] ?? []) as List)
            .where(isGroup)
            .toList();
    final groupNames = [UsedProxy.GLOBAL.name, ...fromGlobal];
    // Only when GLOBAL opts in via `gektusclashx-override`: a curated GLOBAL lists
    // just a subset, so the service groups used by rules (YouTube, Telegram, …)
    // wouldn't otherwise surface. Enumerate them from the full proxy map so
    // every defined group is available (the hidden flag still controls display).
    if (globalState.globalOverrideEnabled.value) {
      final seen = {UsedProxy.GLOBAL.name, ...fromGlobal};
      // proxies.keys arrive alphabetically (Go's json.Marshal sorts map keys),
      // so enumerate in profile-declaration order first, then append any leftover
      // groups not named in proxy-groups (still alphabetical, but a rare tail).
      final declared = globalState.proxyGroupOrder.value;
      final extra = declared
          .where((name) => !seen.contains(name) && isGroup(name))
          .toList();
      groupNames.addAll(extra);
      seen.addAll(extra);
      groupNames.addAll(
        proxies.keys.where((name) => !seen.contains(name) && isGroup(name)),
      );
    }
    final groupsRaw = groupNames.map((groupName) {
      final group = Map<String, dynamic>.from(proxies[groupName] as Map);
      group["all"] = ((group["all"] ?? []) as List)
          .map(
            (name) => proxies[name] != null
                ? Map<String, dynamic>.from(proxies[name] as Map)
                : null,
          )
          .where((proxy) => proxy != null)
          .toList();
      return group;
    }).toList();
    return groupsRaw.map(Group.fromJson).toList(growable: false);
  }

  Future<ProxySwitchResult?> proxySwitch(Map<String, Object?> request) async {
    try {
      return ProxySwitchResult.decode(
          await clashInterface.proxySwitch(request));
    } catch (_) {
      return null;
    }
  }

  Future<List<Connection>> getConnections() async {
    final res = await clashInterface.getConnections();
    final connectionsData = json.decode(res) as Map;
    final connectionsRaw = connectionsData['connections'] as List? ?? [];
    // Rebuild the id->processPath map from scratch each poll so it only holds
    // live connection ids; it used to grow unbounded as ids were only appended.
    final livePaths = <String, String>{};
    final connections = connectionsRaw.map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      // Capture processPath (dropped by the Connection model) so desktop can show the
      // originating app's exe icon.
      final meta = map['metadata'];
      final id = map['id']?.toString();
      if (meta is Map && id != null) {
        final pp = meta['processPath']?.toString() ?? '';
        if (pp.isNotEmpty) livePaths[id] = pp;
      }
      return Connection.fromJson(map);
    }).toList();
    connectionProcessPaths
      ..clear()
      ..addAll(livePaths);
    return connections;
  }

  void closeConnection(String id) {
    clashInterface.closeConnection(id);
  }

  Future<bool> closeConnections() async => clashInterface.closeConnections();

  Future<bool> resetConnections() async => clashInterface.resetConnections();

  Future<List<ExternalProvider>> getExternalProviders() async {
    final externalProvidersRawString =
        await clashInterface.getExternalProviders();
    if (externalProvidersRawString.isEmpty) {
      return [];
    }
    return Isolate.run<List<ExternalProvider>>(
      () {
        final externalProviders =
            (json.decode(externalProvidersRawString) as List<dynamic>)
                .map(
                  (item) => ExternalProvider.fromJson(item),
                )
                .toList();
        return externalProviders;
      },
    );
  }

  Future<ExternalProvider?> getExternalProvider(
      String externalProviderName) async {
    final externalProvidersRawString =
        await clashInterface.getExternalProvider(externalProviderName);
    if (externalProvidersRawString.isEmpty) {
      return null;
    }
    return ExternalProvider.fromJson(json.decode(externalProvidersRawString));
  }

  Future<String> updateGeoData(UpdateGeoDataParams params) =>
      clashInterface.updateGeoData(params);

  Future<String> sideLoadExternalProvider({
    required String providerName,
    required String data,
  }) =>
      clashInterface.sideLoadExternalProvider(
          providerName: providerName, data: data);

  Future<String> updateExternalProvider({
    required String providerName,
  }) async =>
      clashInterface.updateExternalProvider(providerName);

  Future<bool> startListener() => clashInterface.startListener();

  Future<Object?> startDesktopListener() => clashInterface.invoke<Object?>(
        method: ActionMethod.startListener,
        data: 'status',
      );

  Future<void> stopListener() async {
    await clashInterface.stopListener();
  }

  Future<void> healthCheck([String groupName = '']) =>
      clashInterface.healthCheck(groupName);

  Future<Delay> getDelay(String url, String proxyName) async {
    final data = await clashInterface.asyncTestDelay(url, proxyName);
    final payload = json.decode(data) as Map<String, dynamic>;
    if (Platform.isWindows && payload['value'] == -1) {
      final reason = switch (payload['failure']) {
        'missing-proxy' => 'missing-proxy',
        'dns' => 'dns',
        'timeout' => 'timeout',
        'request' => 'request',
        'ipc-timeout' => 'ipc-timeout',
        _ => 'unknown',
      };
      startupLog('latency probe failed: $reason');
    }
    return Delay.fromJson(payload);
  }

  Future<Map<String, dynamic>> getConfig(String id,
      {String? candidatePath}) async {
    final profilePath = candidatePath ?? await appPath.getProfilePath(id);
    final res = await clashInterface.getConfig(profilePath,
        candidate: candidatePath != null);
    if (res.isSuccess) {
      return Map<String, dynamic>.from(res.data as Map);
    } else {
      throw res.message;
    }
  }

  Future<Traffic> getTraffic() async {
    final trafficString = await clashInterface.getTraffic();
    if (trafficString.isEmpty) {
      return Traffic();
    }
    return Traffic.fromMap(json.decode(trafficString));
  }

  Future<IpInfo?> getCountryCode(String ip) async {
    final countryCode = await clashInterface.getCountryCode(ip);
    if (countryCode.isEmpty) {
      return null;
    }
    return IpInfo(
      ip: ip,
      countryCode: countryCode,
    );
  }

  Future<Traffic> getTotalTraffic() async {
    final totalTrafficString = await clashInterface.getTotalTraffic();
    if (totalTrafficString.isEmpty) {
      return Traffic();
    }
    return Traffic.fromMap(json.decode(totalTrafficString));
  }

  Future<int> getMemory() async {
    final value = await clashInterface.getMemory();
    if (value.isEmpty) {
      return 0;
    }
    return int.tryParse(value) ?? 0;
  }

  Future<String> getCoreVersion() async {
    try {
      return await clashInterface.getCoreVersion();
    } catch (_) {
      return '';
    }
  }

  void resetTraffic() {
    clashInterface.resetTraffic();
  }

  void startLog() {
    clashInterface.startLog();
  }

  void stopLog() {
    clashInterface.stopLog();
  }

  void requestGc() {
    clashInterface.forceGc();
  }

  Future<void> destroy() async {
    await clashInterface.destroy();
  }
}

final clashCore = ClashCore();
