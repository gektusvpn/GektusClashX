import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:gektusclashx/providers/state.dart';
import 'package:gektusclashx/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  @override
  void initState() {
    super.initState();
    ref.listenManual(runTimeProvider.select((time) => time != null),
        (_, running) {
      globalState.appController.handleVpnRoutingRunState(running: running);
    });
    ref.listenManual(vpnStateProvider, (prev, next) {
      if (prev == null) return;
      final accessControl = next.vpnProps.accessControl;
      if (!prev.vpnProps.accessControl.sameRoutingAs(accessControl)) {
        globalState.appController.handleVpnAccessControlChange();
      }
      if (prev.stack != next.stack ||
          prev.vpnProps.copyWith(accessControl: accessControl) !=
              next.vpnProps) {
        showTip();
      }
    });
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
