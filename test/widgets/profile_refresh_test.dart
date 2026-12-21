import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/file_logger.dart';
import 'package:gektusclashx/common/system.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/manager/message_manager.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';
import 'package:gektusclashx/views/profiles/add_profile.dart';
import 'package:gektusclashx/views/profiles/profiles.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/scaffold.dart';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../support/news_test_app.dart';

class _RefreshController extends AppController {
  _RefreshController(super.context, super.ref) : _ref = ref;

  final WidgetRef _ref;
  final pending = <String, Completer<void>>{};

  @override
  Future<void> updateProfile(Profile profile, {bool background = false}) async {
    final original = _ref.read(profilesProvider).getProfile(profile.id);
    if (original == null || original.isUpdating) return;
    final notifier = _ref.read(profilesProvider.notifier);
    final refresh = pending[profile.id] = Completer<void>();
    try {
      notifier.updateProfile(profile.id, (p) => p.copyWith(isUpdating: true));
      await refresh.future;
    } finally {
      notifier.updateProfile(profile.id, (p) => p.copyWith(isUpdating: false));
    }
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
  final originalPaths = PathProviderPlatform.instance;
  late Directory logDirectory;
  setUpAll(() async {
    logDirectory =
        await Directory.systemTemp.createTemp('profile-refresh-test-');
    PathProviderPlatform.instance = _TestPaths(logDirectory.path);
  });
  tearDownAll(() async {
    await fileLogger.dispose();
    PathProviderPlatform.instance = originalPaths;
    await logDirectory.delete(recursive: true);
  });

  late _RefreshController controller;

  setUpAll(() async {
    await system.isAndroidTV;
  });

  Future<void> mount(WidgetTester tester, List<Profile> profiles) async {
    initializeNewsTestState();
    globalState.config = globalState.config
        .copyWith(profiles: profiles, currentProfileId: profiles.first.id);
    await tester.pumpWidget(newsTestApp(
      child: Consumer(builder: (context, ref, _) {
        controller = _RefreshController(context, ref);
        globalState.appController = controller;
        return const CommonScaffold(title: 'Profiles', body: ProfilesView());
      }),
    ));
    await tester.pumpAndSettle();
  }

  Profile remote(String id) => Profile(
        id: id,
        label: id,
        url: 'https://example.invalid/$id',
        autoUpdateDuration: const Duration(hours: 1),
      );

  testWidgets(
      'individual refresh shows one delayed indicator and restores menu',
      (tester) async {
    await mount(tester, [remote('first')]);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLocalizations.current.sync));
    await tester.pump();
    expect(controller.pending.keys, ['first']);
    await tester.pump(const Duration(milliseconds: 201));
    expect(find.byType(ExpressiveLoadingIndicator), findsOneWidget);
    controller.pending['first']!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);
  });

  testWidgets('batch refresh counts finished subscriptions with one bar',
      (tester) async {
    await mount(tester, [
      remote('first'),
      remote('second'),
      remote('local').copyWith(url: ''),
    ]);
    final row = find.text('first');
    final before = tester.getRect(row);
    await tester.tap(find.byIcon(Icons.sync));
    await tester.pump(const Duration(milliseconds: 250));
    final progress = find.byType(LinearProgressIndicator);
    expect(progress, findsOneWidget);
    expect(tester.getRect(row), before);
    expect(tester.widget<LinearProgressIndicator>(progress).value, 0);
    expect(controller.pending.keys, unorderedEquals(['first', 'second']));
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    controller.pending['second']!.complete();
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(progress).value, .5);
    controller.pending['first']!.complete();
    await tester.pumpAndSettle();
    expect(progress, findsNothing);
    expect(tester.getRect(row), before);
  });

  testWidgets('dashboard timeout is reported once and refresh can be retried',
      (tester) async {
    initializeNewsTestState();
    final profile = remote('news-test');
    globalState.config = globalState.config.copyWith(profiles: [profile]);
    await tester.pumpWidget(newsTestApp(
      withNews: false,
      subscriptionUrl: profile.url,
      watchProfileUpdating: (ref) =>
          ref.watch(profilesProvider).first.isUpdating,
      child: Consumer(builder: (context, ref, _) {
        controller = _RefreshController(context, ref);
        globalState.appController = controller;
        return MessageManager(
            child: Navigator(
          key: globalState.navigatorKey,
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => const HeroConnect()),
        ));
      }),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Обновить'));
    await tester.pump();
    final first = controller.pending[profile.id]!
      ..completeError(DioException(
        type: DioExceptionType.connectionTimeout,
        requestOptions: RequestOptions(path: profile.url),
      ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(find.text(AppLocalizations.current.profileImportNetworkError),
        findsOneWidget);
    expect(find.textContaining(profile.url), findsNothing);
    await tester.tap(find.text('Обновить'));
    await tester.pump();
    expect(controller.pending[profile.id], isNot(same(first)));
    controller.pending[profile.id]!.complete();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
  });

  testWidgets(
      'resume only refreshes due subscriptions and ignores duplicate triggers',
      (tester) async {
    await mount(tester, [
      remote('first'),
      remote('fresh').copyWith(lastUpdateDate: DateTime.now()),
      remote('disabled').copyWith(autoUpdate: false),
      remote('local').copyWith(url: ''),
    ]);
    final task = controller.autoUpdateProfiles();
    final initial = controller.pending['first']!;
    await controller.autoUpdateProfiles();
    expect(controller.pending.keys, ['first']);
    expect(controller.pending['first'], same(initial));
    initial.complete();
    await task;
  });

  testWidgets('transient failure backs off and stops retrying after success',
      (tester) async {
    await mount(tester, [remote('first')]);
    final task = controller.autoUpdateProfiles();
    final first = controller.pending['first']!
      ..completeError(const SocketException('offline'));
    await task;
    await tester.pump(const Duration(seconds: 59));
    await controller.autoUpdateProfiles();
    expect(controller.pending['first'], same(first));
    await tester.pump(const Duration(seconds: 1));
    final retry = controller.pending['first']!;
    expect(retry, isNot(same(first)));
    retry.complete();
    await tester.pump(const Duration(minutes: 6));
    expect(controller.pending['first'], same(retry));
  });

  testWidgets('a retry is dropped if the subscription has been disabled',
      (tester) async {
    await mount(tester, [remote('first')]);
    final task = controller.autoUpdateProfiles();
    final first = controller.pending['first']!
      ..completeError(TimeoutException('network'));
    await task;
    controller._ref
        .read(profilesProvider.notifier)
        .updateProfile('first', (p) => p.copyWith(autoUpdate: false));
    await tester.pump(const Duration(minutes: 1));
    expect(controller.pending['first'], same(first));
  });

  testWidgets('the Android scheduled job checks only the active profile',
      (tester) async {
    await mount(tester, [remote('first'), remote('second')]);
    final task = controller.autoUpdateProfiles(currentOnly: true);
    controller.pending['first']!.complete();
    await task;
    expect(controller.pending.keys, ['first']);
  });

  testWidgets('a fast startup update does not schedule a second download',
      (tester) async {
    await mount(tester, [remote('first')]);
    final task = controller.autoUpdateProfiles(onStartup: true);
    final first = controller.pending['first']!..complete();
    await task;
    await tester.pump(const Duration(seconds: 2));
    expect(controller.pending['first'], same(first));
  });

  testWidgets(
      'import dialog explains a link and returns only a valid trimmed URL',
      (tester) async {
    initializeNewsTestState();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 760);
    addTearDown(tester.view.reset);
    String? result;
    await tester.pumpWidget(newsTestApp(
      textScaler: const TextScaler.linear(1.3),
      child: Builder(
          builder: (context) => TextButton(
              onPressed: () async {
                result = await showDialog<String>(
                    context: context, builder: (_) => const URLFormDialog());
              },
              child: const Text('Import'))),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(find.text('Ссылка на подписку'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'file:///test');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text(AppLocalizations.current.subscriptionLinkInvalid),
        findsOneWidget);
    await tester.enterText(
        find.byType(TextFormField), ' https://example.invalid/link ');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(result, 'https://example.invalid/link');
    expect(tester.takeException(), isNull);
  });
}
