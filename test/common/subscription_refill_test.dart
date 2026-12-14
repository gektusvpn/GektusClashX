import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/state.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  test('HTTP refill timestamp persists and disappears when omitted', () async {
    globalState.config = const Config(themeProps: ThemeProps());
    globalState.packageInfo = PackageInfo(
      appName: 'GektusClashX',
      packageName: 'com.gektus.clashx',
      version: '0.5.7',
      buildNumber: '1',
    );
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var includeRefill = true;
    server.listen((request) async {
      final response = request.response;
      response.headers.set('subscription-userinfo', 'total=1024');
      if (includeRefill) {
        response.headers.set('Subscription-Refill-Date', '1800000000');
      }
      response.write('proxies: []');
      await response.close();
    });

    final draft = Profile.normal(url: 'http://127.0.0.1:${server.port}/sub');
    final (profile: profile, bytes: _) =
        await draft.download(shouldSendHeaders: false);
    expect(profile.subscriptionInfo!.total, 1024);
    expect(profile.providerHeaders['subscription-refill-date'], '1800000000');
    expect(
      Profile.fromJson(jsonDecode(jsonEncode(profile))).trafficRefillDate,
      DateTime.fromMillisecondsSinceEpoch(1800000000000),
    );
    includeRefill = false;
    final (profile: updated, bytes: _) =
        await profile.download(shouldSendHeaders: false);
    expect(updated.providerHeaders.containsKey('subscription-refill-date'),
        isFalse);
    expect(updated.trafficRefillDate, isNull);
  });

  test('invalid, nonpositive and out-of-range refill timestamps are ignored',
      () {
    for (final value in ['2027-05-01', '0x1234', '0', '-1', '99999999999999']) {
      final profile = Profile.normal()
          .copyWith(providerHeaders: {'subscription-refill-date': value});
      expect(profile.trafficRefillDate, isNull, reason: value);
    }
  });
}
