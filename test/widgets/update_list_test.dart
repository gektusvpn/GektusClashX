import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/clash/interface.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/proxies/providers.dart';
import 'package:gektusclashx/views/resources.dart';
import 'package:gektusclashx/widgets/sheet.dart';
import 'package:gektusclashx/widgets/update_list.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../support/news_test_app.dart';

class _GeoCore extends Fake implements ClashHandlerInterface {
  final pending = Completer<String>();
  final files = <String>[];

  @override
  Future<String> updateGeoData(UpdateGeoDataParams params) {
    files.add(params.geoName);
    return pending.future;
  }
}

class _TestPaths extends PathProviderPlatform {
  _TestPaths(this.root);
  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
  @override
  Future<String?> getTemporaryPath() async => root;
  @override
  Future<String?> getDownloadsPath() async => root;
}

void main() {
  testWidgets('desktop sources close on the right and keep refresh reachable',
      (tester) async {
    initializeNewsTestState();
    globalState.appState = globalState.appState.copyWith(providers: [
      for (var i = 0; i < 20; i++)
        ExternalProvider(
            name: 'Source $i',
            type: 'Rule',
            vehicleType: 'HTTP',
            count: 100,
            updateAt: DateTime.now()),
    ]);
    await tester.pumpWidget(newsTestApp(
        child: Builder(
            builder: (context) => TextButton(
                onPressed: () => showExtend<void>(context,
                    builder: (_, type) => ProvidersView(type: type)),
                child: const Text('Open')))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final strings = AppLocalizations.current;
    expect(find.byType(BackButton), findsNothing);
    expect(tester.getCenter(find.byType(CloseButton)).dx,
        greaterThan(tester.getCenter(find.text(strings.providers)).dx));
    final batch = find.text(strings.updateAllProviders).hitTestable();
    final position = tester.getCenter(batch);
    await tester.drag(find.byType(UpdateItem).first, const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(tester.getCenter(batch), position);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProvidersView), findsNothing);
  });

  testWidgets('resources reveal the URL and can close during a batch',
      (tester) async {
    initializeNewsTestState();
    final paths = PathProviderPlatform.instance;
    final dir = Directory.systemTemp.createTempSync('geo-list-');
    PathProviderPlatform.instance = _TestPaths(dir.path);
    addTearDown(() {
      PathProviderPlatform.instance = paths;
      dir.deleteSync(recursive: true);
    });
    final core = _GeoCore();
    clashCore.clashInterface = core;
    await tester.pumpWidget(newsTestApp(child: const ResourcesView()));
    await tester.pumpAndSettle();
    final strings = AppLocalizations.current;
    expect(find.byType(SelectableText), findsNothing);
    await tester.tap(find.text('github.com').first);
    await tester.pumpAndSettle();
    expect(tester.widget<SelectableText>(find.byType(SelectableText)).data,
        endsWith('/geoip.dat'));
    await tester.tap(find.text(strings.updateAllGeoData));
    await tester.pump();
    expect(core.files, ['GeoIP.dat']);
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, strings.updateAllGeoData))
            .onPressed,
        isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    core.pending.complete('');
    await tester.pumpAndSettle();
    expect(
        core.files,
        unorderedEquals(
            ['GeoIP.dat', 'GeoSite.dat', 'geoip.metadb', 'ASN.mmdb']));
    expect(tester.takeException(), isNull);
  });
}
