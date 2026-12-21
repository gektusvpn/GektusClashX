import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gektusclashx/common/print.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _Choice { later, never, setup }

/// Only offer the exemption in the foreground after the VPN has started.
class BatteryPromptHost extends StatefulWidget {
  const BatteryPromptHost({
    super.key,
    required this.connected,
    required this.isExempt,
    required this.request,
    required this.child,
  });

  final bool connected;
  final Future<bool> Function() isExempt;
  final Future<void> Function() request;
  final Widget child;

  @override
  State<BatteryPromptHost> createState() => _BatteryPromptHostState();
}

class _BatteryPromptHostState extends State<BatteryPromptHost>
    with WidgetsBindingObserver {
  // The earlier native prompt wrote flutter.battery_opt_prompted.
  static const _never = 'battery_opt_prompted';
  static const _later = 'battery_prompt_after';
  Timer? _timer;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  @override
  void didUpdateWidget(BatteryPromptHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.connected != widget.connected) _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _schedule();

  bool get _eligible =>
      mounted &&
      widget.connected &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void _schedule() {
    _timer?.cancel();
    if (!_eligible || _busy) return;
    // Let startup dialogs take priority. If another route is open, wait
    // for the next connection or resume instead of stacking prompts.
    _timer = Timer(const Duration(seconds: 8), _offer);
  }

  Future<void> _offer() async {
    if (!_eligible || _busy || ModalRoute.isCurrentOf(context) != true) return;
    _busy = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if ((prefs.getBool(_never) ?? false) ||
          (prefs.getInt(_later) ?? 0) > DateTime.now().millisecondsSinceEpoch ||
          !_eligible ||
          await widget.isExempt()) {
        return;
      }
      if (!mounted || !_eligible || ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      final choice = await showDialog<_Choice>(
        context: context,
        builder: (context) {
          final strings = AppLocalizations.of(context);
          return AlertDialog(
            scrollable: true,
            constraints: const BoxConstraints(maxWidth: 440),
            title: Text(strings.batteryPromptTitle),
            content: Text(strings.batteryPromptBody),
            actionsOverflowDirection: VerticalDirection.up,
            actionsOverflowButtonSpacing: 8,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, _Choice.never),
                child: Text(strings.batteryPromptNever),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, _Choice.later),
                child: Text(strings.appUpdateLater),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, _Choice.setup),
                child: Text(strings.batteryPromptSetup),
              ),
            ],
          );
        },
      );
      if (choice == _Choice.never) {
        await prefs.setBool(_never, true);
      } else {
        await prefs.setInt(_later,
            DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch);
        if (choice == _Choice.setup && _eligible) await widget.request();
      }
    } catch (error) {
      commonPrint.log('Battery prompt failed: $error');
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
