import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/core.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/subscription_schedule.dart';
import 'package:gektusclashx/controller.dart';
import 'package:gektusclashx/models/config.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';

const subscriptionChannel = MethodChannel('com.gektus.clashx/subscriptions');

Future<void> _schedule(int? deadline) async {
  try {
    await subscriptionChannel.invokeMethod<void>('schedule', deadline);
  } on PlatformException catch (error) {
    commonPrint.log('Subscription scheduling failed: ${error.code}');
  }
}

void attachSubscriptionSchedule(WidgetRef ref) {
  subscriptionChannel.setMethodCallHandler((call) async {
    if (call.method != 'refresh') throw MissingPluginException();
    if (!ref.read(initProvider)) return true;
    return globalState.appController.autoUpdateProfiles(currentOnly: true);
  });
  ref.listenManual(currentProfileProvider.select(subscriptionDeadline),
      (_, deadline) => unawaited(_schedule(deadline)),
      fireImmediately: true);
}

/// Reuse the application's profile validation and journal without booting the UI,
/// starting a tunnel, requesting permissions or applying a different profile.
Future<void> runSubscriptionWorker() async {
  var retry = true;
  int? nextDeadline;
  try {
    await globalState.initApp(await system.version);
    final profile = globalState.config.currentProfile;
    if (profile == null || !subscriptionDue(profile, DateTime.now())) {
      nextDeadline = subscriptionDeadline(profile);
      retry = false;
      return;
    }
    if (!await clashCore.preload() || !await clashCore.isInit) return;
    await clashCore.setUiActive(false);
    Future<bool> stillRunning() async {
      final state = await clashCore
          .proxySwitch({'query': true, 'profile-id': profile.id});
      return state?.status == 'state';
    }

    if (!await stillRunning()) return;
    final ready = Completer<AppController>();
    runApp(ProviderScope(child: Consumer(builder: (context, ref, _) {
      ref.watch(profilesProvider);
      if (!ready.isCompleted) {
        final controller =
            AppController(context, ref, beginBackgroundApply: () async {
          if (!await stillRunning()) return false;
          return await subscriptionChannel.invokeMethod<bool>('beginApply') ??
              false;
        });
        globalState.appController = controller;
        ready.complete(controller);
      }
      return const SizedBox.shrink();
    })));
    final controller = await ready.future.timeout(const Duration(seconds: 10));
    retry = await controller.autoUpdateProfiles(currentOnly: true);
    await configureNotifications(
        globalState.config.currentProfile, globalState.config.profiles);
    nextDeadline = subscriptionDeadline(globalState.config.currentProfile);
  } catch (error) {
    commonPrint.log('Subscription worker failed: ${error.runtimeType}');
  } finally {
    await subscriptionChannel
        .invokeMethod<void>('done', {'retry': retry, 'next': nextDeadline});
  }
}
