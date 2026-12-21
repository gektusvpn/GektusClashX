import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/clash/interface.dart';
import 'package:gektusclashx/common/announcement.dart';
import 'package:gektusclashx/common/core_compatibility.dart';
import 'package:gektusclashx/common/subscription_fallback.dart';
import 'package:gektusclashx/common/subscription_headers.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/services/subscription_notification_service.dart';
import 'package:gektusclashx/state.dart';

class _Core extends Fake implements ClashHandlerInterface {
  @override
  String getCoreVersion() => 'v1.19.34';
}

void main() {
  late Profile draft;
  final headers = <String, String>{};

  setUp(() async {
    headers.clear();
    clashCore.clashInterface = _Core();
    globalState.config = const Config(
      themeProps: ThemeProps(),
      patchClashConfig: ClashConfig(globalUa: 'HeaderTest'),
    );
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      headers.forEach((key, value) => request.response.headers.set(key, value));
      request.response.write('proxies: []');
      await request.response.close();
    });
    draft = Profile.normal(url: 'http://127.0.0.1:${server.port}/sub');
  });

  test('profile-logo is a fallback on import and refresh', () async {
    const shared = 'https://example.org/shared.png';
    const legacy = 'https://example.org/legacy.svg';
    const current = 'https://example.org/current.svg';
    headers.addAll({
      'Profile-Logo': shared,
      'profile-icon': 'https://example.org/icon.png',
      'profile-icon-url': 'https://example.org/icon-url.png',
    });
    var profile = draft;
    Future<String?> refresh() async {
      profile = (await profile.download(shouldSendHeaders: false)).profile;
      return profile.subscriptionHeaders.serviceLogoUrl;
    }

    expect(await refresh(), shared);
    expect(profile.providerHeaders, {'profile-logo': shared});
    headers['gektusclashx-servicelogo'] = legacy;
    expect(await refresh(), legacy);
    headers['gektusclashx-service-logo-url'] = current;
    expect(await refresh(), current);
    headers
      ..remove('gektusclashx-service-logo-url')
      ..remove('gektusclashx-servicelogo')
      ..['Profile-Logo'] = 'base64:${base64.encode(utf8.encode(shared))}';
    expect(await refresh(), shared);
    headers.remove('Profile-Logo');
    expect(await refresh(), isNull);
  });

  test('only the current minimum core version gates a subscription', () async {
    headers['flclashx-min-core-version'] = '999.0.0';
    headers[minCoreVersionHeader] = 'v1.19.34';
    final result = await draft.download(shouldSendHeaders: false);
    expect(result.profile.providerHeaders, {minCoreVersionHeader: '1.19.34'});

    headers['flclashx-min-core-version'] = '1.0.0';
    headers[minCoreVersionHeader] = '1.19.35';
    await expectLater(draft.download(shouldSendHeaders: false),
        throwsA(isA<CoreCompatibilityException>()));
  });

  test('old headers cannot gate import, move a profile or change its settings',
      () async {
    headers.addAll({
      'FlClashX-Min-Core-Version': '999.0.0',
      'flclashx-newdomain': 'other.example',
      'flclashx-fallback': 'backup.example',
      'flclashx-custom': 'update',
      'flclashx-showconfig': 'true',
      'flclashx-announce': 'Ignored',
      'announce': 'Standard',
      'support-url': 'https://help.example',
      'profile-update-interval': '6',
      'subscription-userinfo': 'total=1024',
    });
    final result = await draft.download(shouldSendHeaders: false);
    final profile = result.profile;
    expect(profile.url, draft.url);
    expect(profile.providerHeaders, {
      'announce': 'Standard',
      'support-url': 'https://help.example',
      'profile-update-interval': '6',
    });
    expect(profile.autoUpdateDuration, const Duration(hours: 6));
    expect(profile.subscriptionInfo?.total, 1024);
    expect(profile.showRuntimeConfig, isFalse);
    expect(Announcement.fromHeaders(profile.providerHeaders)?.text, 'Standard');
  });

  test('mixed prefixes never supply missing fields, even after refresh',
      () async {
    headers.addAll({
      'GektusClashX-ServiceName':
          'base64:${base64.encode(utf8.encode("Сервис"))}',
      'flclashx-servicename': 'Old',
      'flclashx-custom': 'update',
      'gektusclashx-view': 'sort:name',
      'gektusclashx-support-image': 'ignored',
      'gektusclashx-announce': 'New',
      'flclashx-announce-title': 'Old title',
    });
    final first = (await draft.download(shouldSendHeaders: false)).profile;
    expect(first.serviceName, 'Сервис');
    expect(first.managedLocationsView, isNull);
    expect(
        first.providerHeaders.keys,
        unorderedEquals([
          'gektusclashx-servicename',
          'gektusclashx-view',
          'gektusclashx-announce',
        ]));
    expect(Announcement.fromHeaders(first.providerHeaders)?.title, isNull);

    headers.remove('GektusClashX-ServiceName');
    headers['gektusclashx-custom'] = 'update';
    final refreshed = (await first.download(shouldSendHeaders: false)).profile;
    expect(refreshed.serviceName, isNull);
    expect(refreshed.managedLocationsView, 'sort:name');
  });

  test('canonical fields win over legacy fields on import', () async {
    headers.addAll({
      'GektusClashX-Apply': 'managed',
      'gektusclashx-custom': 'add',
      'gektusclashx-view': 'card:min',
      'gektusclashx-service-name': 'VGVzdA==',
      'gektusclashx-servicename': 'Legacy',
      'gektusclashx-servicelogo': 'old',
      'gektusclashx-service-logo-url': 'https://example.org/logo.svg',
      'gektusclashx-branding':
          'direction:row; shape:circle; name-style:slanted',
      'gektusclashx-servicelogo-direction': 'column',
      'gektusclashx-palette':
          'color:#AECC8B; variant:tonalSpot; pure-black:false',
      'gektusclashx-hex': 'ffffff:vibrant:pureBlack',
      'gektusclashx-android-secure': 'true',
      'gektusclashx-androidsecure': 'false',
      'gektusclashx-show-config': 'false',
      'gektusclashx-showconfig': 'true',
      'gektusclashx-global-mode': 'false',
      'gektusclashx-globalmode': 'true',
      'gektusclashx-github-proxy': 'https://proxy.example/gh',
      'gektusclashx-gh-proxy': 'https://old.example',
      'gektusclashx-buy-plan-url': 'https://example.org/plan?a=1;b=2',
      'gektusclashx-buy-traffic-url': 'https://example.org/traffic',
      'gektusclashx-buyplan': 'https://old.example/plan',
      'gektusclashx-buytraffic': 'https://old.example/traffic',
      'gektusclashx-new-domain': 'NEW.example',
      'gektusclashx-newdomain': 'old.example',
      for (final key in SubscriptionHeaders.retired) key: 'retired',
    });
    final url = '${draft.url}/sub?token=abc';
    final profile =
        (await draft.copyWith(url: url).download(shouldSendHeaders: false))
            .profile;
    expect(profile.url, url.replaceFirst('127.0.0.1', 'new.example'));
    expect(
        profile.providerHeaders.keys
            .toSet()
            .intersection(SubscriptionHeaders.retired),
        isEmpty);
    final data = profile.subscriptionHeaders;
    expect(data.apply, SubscriptionApply.managed);
    expect(profile.managedLocationsView, 'card:min');
    expect(data.serviceName, 'VGVzdA==');
    expect(data.serviceLogoUrl, 'https://example.org/logo.svg');
    expect(data.branding, (row: true, shape: 'circle', slantedName: true));
    expect(data.githubProxy, 'https://proxy.example/gh');
    expect(data.androidSecure, isTrue);
    expect(data.globalMode, isFalse);
    expect(profile.showRuntimeConfig, isFalse);
    expect(data.buyPlanUrl, 'https://example.org/plan?a=1;b=2');
    expect(data.buyTrafficUrl, 'https://example.org/traffic');
    final palette = data.palette(const ThemeProps(pureBlack: true))!;
    expect(palette.primaryColor, 0xffaecc8b);
    expect(palette.schemeVariant.name, 'tonalSpot');
    expect(palette.pureBlack, isFalse);
  });

  test('refresh clears removed fields and ignores malformed host changes',
      () async {
    headers.addAll({
      'gektusclashx-apply': 'managed',
      'gektusclashx-settings': 'open-logs:true',
      'gektusclashx-service-name':
          'base64:${base64.encode(utf8.encode("Сервис 🌍"))}',
      'gektusclashx-new-domain': 'user@unsafe.example:443',
      'gektusclashx-newdomain': 'old.example',
    });
    final first = (await draft.download(shouldSendHeaders: false)).profile;
    expect(first.serviceName, 'Сервис 🌍');
    expect(first.url, draft.url);
    expect(first.subscriptionHeaders.managedSettings,
        {SubscriptionSetting.openLogs: true});
    headers.clear();
    final refreshed = (await first.download(shouldSendHeaders: false)).profile;
    expect(refreshed.subscriptionHeaders.managedSettings, isEmpty);
    expect(refreshed.serviceName, isNull);
  });

  test('old profiles retain their formatting until replaced', () {
    const data = SubscriptionHeaders({
      'gektusclashx-custom': 'add',
      'gektusclashx-servicename': 'VGVzdA==',
      'gektusclashx-servicelogo-shape': 'slanted',
      'gektusclashx-servicelogo-direction': 'row',
      'gektusclashx-servicename-style': 'slanted',
      'gektusclashx-settings': 'minimize,autostart',
      'gektusclashx-buyplan': 'https://example.org/plan',
      'gektusclashx-androidsecure': 'true',
      'gektusclashx-showconfig': 'true',
      'gektusclashx-globalmode': 'false',
      'gektusclashx-gh-proxy': 'https://proxy.example',
    });
    expect(data.apply, SubscriptionApply.once);
    expect(data.managedSettings, isEmpty);
    expect(data.settings.length, 7);
    expect(data.settings[SubscriptionSetting.autoRun], isTrue);
    expect(data.settings[SubscriptionSetting.autoLaunch], isFalse);
    expect(data.settings[SubscriptionSetting.closeConnections], isFalse);
    expect(data.serviceName, 'Test');
    expect(data.branding, (row: true, shape: 'slanted', slantedName: true));
    expect(data.buyPlanUrl, 'https://example.org/plan');
    expect(data.androidSecure, isTrue);
    expect(data.showConfig, isTrue);
    expect(data.globalMode, isFalse);
    expect(data.githubProxy, 'https://proxy.example');
  });

  test('partial fields inherit personal values, not discarded aliases', () {
    const data = SubscriptionHeaders({
      'gektusclashx-apply': 'once',
      'gektusclashx-custom': 'update',
      'gektusclashx-branding': 'direction:row',
      'gektusclashx-servicename-style': 'slanted',
      'gektusclashx-palette': 'variant:expressive; color:invalid',
      'gektusclashx-hex': 'ffffff',
      'gektusclashx-settings': 'auto-run:TRUE; open-logs:0; unknown:true',
    });
    const personal = ThemeProps(primaryColor: 0xff123456, pureBlack: true);
    expect(data.palette(personal)?.primaryColor, personal.primaryColor);
    expect(data.palette(personal)?.pureBlack, isTrue);
    expect(data.palette(personal)?.schemeVariant.name, 'expressive');
    expect(data.branding.slantedName, isFalse);
    expect(data.managedSettings, isEmpty);
    expect(data.settings, {SubscriptionSetting.autoRun: true});
    expect(
        data.settings
            .applyTo(const AppSettingProps(closeConnections: true))
            .closeConnections,
        isTrue);
    expect(
        const SubscriptionHeaders(
                {'gektusclashx-apply': 'bad', 'gektusclashx-custom': 'update'})
            .apply,
        isNull);
  });

  test(
      'Android renewal prefers a web plan, falls back to support or hides the action',
      () {
    const action = SubscriptionNotificationService.actionFor;
    final profile = draft.copyWith(providerHeaders: const {
      'support-url': 'https://help.example',
      'gektusclashx-buy-plan-url': 'https://plan.example',
    });
    expect(action(profile), (url: 'https://plan.example', renew: true));
    expect(
        action(profile.copyWith(providerHeaders: const {
          'support-url': 'https://help.example',
          'gektusclashx-buy-plan-url': 'bad',
        })),
        (url: 'https://help.example', renew: false));
    expect(action(draft), isNull);
  });

  test('both domain headers accept a bare hostname only', () {
    for (final invalid in [
      'https://x.com',
      'empty..label',
      '@example.org',
      'x:443',
      'x:80',
      'x/y',
      'x?a',
      'x#f',
      'x y',
      '-bad.com'
    ]) {
      expect(validSubscriptionDomain(invalid), isNull, reason: invalid);
      expect(SubscriptionHeaders({'gektusclashx-newdomain': invalid}).newDomain,
          isNull,
          reason: invalid);
    }
    expect(validSubscriptionDomain(' Backup.Example '), 'backup.example');
  });
}
