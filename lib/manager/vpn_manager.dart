import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/providers/state.dart';
import 'package:gektusclashx/state.dart';

class VpnManager extends ConsumerStatefulWidget {
  const VpnManager({
    super.key,
    required this.child,
  });
  final Widget child;

  @override
  ConsumerState<VpnManager> createState() => _VpnContainerState();
}

class _VpnContainerState extends ConsumerState<VpnManager> {
  Locale? _notificationLocale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Platform.isAndroid) return;

    // The resolved locale also changes when following the system language.
    // Only refresh the ongoing notification, leaving the tunnel untouched.
    final locale = Localizations.localeOf(context);
    final previous = _notificationLocale;
    _notificationLocale = locale;
    if (previous != null &&
        previous != locale &&
        ref.read(runTimeProvider) != null &&
        globalState.isAppControllerReady) {
      globalState.appController.initForegroundCache();
    }
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(runTimeProvider.select((time) => time != null),
        (_, running) {
      globalState.appController.handleVpnRoutingRunState(running: running);
    });
    if (Platform.isAndroid) {
      ref.listenManual(
          networkSettingProvider.select((props) => props.routeMode),
          (_, __) => _applyRouteSettings());
      ref.listenManual(
          appSettingProvider.select((props) => props.overrideNetworkSettings),
          (_, __) => _applyRouteSettings());
      ref.listenManual(patchClashConfigProvider.select((config) => config.tun),
          (previous, next) {
        if (previous?.stack != next.stack ||
            !listEquals(previous?.routeAddress, next.routeAddress) ||
            !listEquals(
                previous?.routeExcludeAddress, next.routeExcludeAddress)) {
          _applyRouteSettings();
        }
      });
    }
    ref.listenManual(vpnStateProvider, (prev, next) {
      if (prev == null) return;
      final accessControl = next.vpnProps.accessControl;
      if (!prev.vpnProps.accessControl.sameRoutingAs(accessControl)) {
        globalState.appController.handleVpnAccessControlChange();
      }
      if (Platform.isAndroid && prev.vpnProps.ipv6 != next.vpnProps.ipv6) {
        _applyRouteSettings();
      }
      // Android compares the confirmed stack with the running TUN, just like
      // its routes and MTU. A UI stack change alone may be overridden by YAML.
      if ((!Platform.isAndroid && prev.stack != next.stack) ||
          prev.vpnProps.copyWith(
                accessControl: accessControl,
                ipv6: Platform.isAndroid
                    ? next.vpnProps.ipv6
                    : prev.vpnProps.ipv6,
              ) !=
              next.vpnProps) {
        showTip();
      }
    });
  }

  void _applyRouteSettings() {
    globalState.appController.applyProfileDebounce(silence: true);
  }

  void showTip() {
    debouncer.call(
      FunctionTag.vpnTip,
      () {
        if (ref.read(runTimeProvider.notifier).isStart) {
          globalState.showNotifier(
            appLocalizations.vpnTip,
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
