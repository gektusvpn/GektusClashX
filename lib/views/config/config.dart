import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/models/clash_config.dart';
import 'package:gektusclashx/providers/config.dart'
    show patchClashConfigProvider;
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/config/dns.dart';
import 'package:gektusclashx/views/config/general.dart';
import 'package:gektusclashx/views/config/network.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class ConfigView extends StatefulWidget {
  const ConfigView({super.key});

  @override
  State<ConfigView> createState() => _ConfigViewState();
}

class _ConfigViewState extends State<ConfigView> {
  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      ListItem.open(
        title: Text(appLocalizations.general),
        subtitle: Text(appLocalizations.generalDesc),
        leading: const Icon(Icons.build_rounded),
        trailing: const Icon(Icons.chevron_right_rounded),
        delegate: OpenDelegate(
          title: appLocalizations.general,
          widget: const GeneralListView(),
          blur: false,
        ),
      ),
      ListItem.open(
        title: Text(appLocalizations.network),
        subtitle: Text(appLocalizations.networkDesc),
        leading: const Icon(Icons.vpn_key_rounded),
        trailing: const Icon(Icons.chevron_right_rounded),
        delegate: OpenDelegate(
          title: appLocalizations.network,
          blur: false,
          widget: const NetworkListView(),
        ),
      ),
      ListItem.open(
        title: const Text("DNS"),
        subtitle: Text(appLocalizations.dnsDesc),
        leading: const Icon(Icons.dns_rounded),
        trailing: const Icon(Icons.chevron_right_rounded),
        delegate: OpenDelegate(
          title: "DNS",
          action: Consumer(
              builder: (_, ref, __) => IconButton(
                    onPressed: () async {
                      final res = await globalState.showMessage(
                        title: appLocalizations.reset,
                        message: TextSpan(
                          text: appLocalizations.resetTip,
                        ),
                      );
                      if (res != true) {
                        return;
                      }
                      ref.read(patchClashConfigProvider.notifier).updateState(
                            (state) => state.copyWith(
                              dns: defaultDns,
                            ),
                          );
                    },
                    tooltip: appLocalizations.reset,
                    icon: const Icon(
                      Icons.replay,
                    ),
                  )),
          widget: const DnsListView(),
          blur: false,
        ),
      )
    ];
    return SettingsList(children: [SettingsGroup(children: items)]);
  }
}
