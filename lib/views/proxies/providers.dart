import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/models/core.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/update_list.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart';

class ProvidersView extends ConsumerStatefulWidget {
  const ProvidersView({super.key, this.type = SheetType.page});

  final SheetType type;

  @override
  ConsumerState<ProvidersView> createState() => _ProvidersViewState();
}

class _ProvidersViewState extends ConsumerState<ProvidersView> {
  Future<void> _updateProviders([ExternalProvider? only]) async {
    final sources = ref.read(providersProvider).where((source) =>
        source.vehicleType == 'HTTP' &&
        !source.isUpdating &&
        (only == null || source.name == only.name));
    final controller = globalState.appController;
    final messages = <String>[];
    await Future.wait(sources.map((source) async {
      controller.setProvider(source.copyWith(isUpdating: true));
      ExternalProvider? updated;
      try {
        final message =
            await clashCore.updateExternalProvider(providerName: source.name);
        if (message.isNotEmpty) messages.add('${source.name}: $message');
        updated = await clashCore.getExternalProvider(source.name);
      } catch (error) {
        messages.add('${source.name}: $error');
      } finally {
        // Keep the last snapshot usable when the core has no fresh metadata.
        if (controller.context.mounted) {
          controller.setProvider(updated ?? source);
        }
      }
    }));
    if (!controller.context.mounted) return;
    controller.updateGroupsDebounce();
    if (mounted && messages.isNotEmpty) {
      await globalState.showMessage(
        title: appLocalizations.tip,
        message: TextSpan(
            text: messages.join('\n'), style: context.textTheme.titleMedium),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(providersProvider);
    final sections = <Widget>[];
    for (final (kind, label) in [
      ('Proxy', appLocalizations.proxyProviders),
      ('Rule', appLocalizations.ruleProviders),
    ]) {
      final items = providers.where((item) => item.type == kind);
      if (items.isEmpty) continue;
      sections.add(SettingsSection(
        title: label,
        child: SettingsGroup(children: [
          for (final item in items)
            ProviderItem(
              provider: item,
              onUpdate: item.vehicleType == 'HTTP'
                  ? () => _updateProviders(item)
                  : null,
            ),
        ]),
      ));
    }
    return AdaptiveSheetScaffold(
      type: widget.type,
      title: appLocalizations.providers,
      body: sections.isEmpty
          ? Center(child: Text(appLocalizations.noData))
          : UpdateList(
              sections: sections,
              label: appLocalizations.updateAllProviders,
              onUpdateAll: providers.any((p) => p.vehicleType == 'HTTP') &&
                      !providers.any((e) => e.isUpdating)
                  ? _updateProviders
                  : null,
            ),
    );
  }
}

class ProviderItem extends StatelessWidget {
  const ProviderItem({super.key, required this.provider, this.onUpdate});

  final ExternalProvider provider;
  final VoidCallback? onUpdate;

  @override
  Widget build(BuildContext context) {
    final count = provider.count;
    final locale = Localizations.localeOf(context).toString();
    return UpdateItem(
      name: provider.name,
      updated: provider.updateAt,
      badge:
          count > 0 ? NumberFormat.decimalPattern(locale).format(count) : null,
      badgeDescription:
          count > 0 ? appLocalizations.providerEntries(count) : null,
      busy: provider.isUpdating,
      onUpdate: onUpdate,
      details: provider.subscriptionInfo == null
          ? null
          : SubscriptionInfoView(subscriptionInfo: provider.subscriptionInfo),
    );
  }
}
