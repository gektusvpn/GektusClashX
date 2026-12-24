import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/app_update.dart';
import 'package:gektusclashx/common/macos_updater.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';

import 'controller.dart';
import 'desktop_notices.dart';
import 'protocol.dart';
import 'source.dart';

String _date(BuildContext context, DateTime value) {
  final l = MaterialLocalizations.of(context);
  final t = value.toLocal();
  return '${l.formatMediumDate(t)}  ${l.formatTimeOfDay(TimeOfDay.fromDateTime(t), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
}

IconData _icon(Notice item) => switch (item.type) {
      'update' => Icons.system_update_alt_rounded,
      'warning' || 'critical' => Icons.warning_amber_rounded,
      'maintenance' => Icons.build_outlined,
      'promo' => Icons.local_offer_outlined,
      'news' => Icons.newspaper_rounded,
      _ => Icons.info_outline_rounded,
    };

Future<void> showNotifications(BuildContext context, {String? target}) async {
  await showExtend<void>(context,
      props: const ExtendProps(maxWidth: 480),
      builder: (context, type) => AdaptiveSheetScaffold(
          type: type,
          title: AppLocalizations.of(context).notifyCenter,
          actions: [
            const _Refresh(),
            CommonHeaderIconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: AppLocalizations.of(context).settings,
                onPressed: () => showExtend<void>(context,
                    props: const ExtendProps(maxWidth: 460),
                    builder: (context, type) => AdaptiveSheetScaffold(
                        type: type,
                        title: AppLocalizations.of(context).notifyCenter,
                        body: const NotifySettings()))),
          ],
          body: NotificationCenter(target: target)));
}

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(notifyProvider);
    if (!model.enabled ||
        (ref.watch(isAndroidTVProvider).valueOrNull ?? false)) {
      return const SizedBox.shrink();
    }
    return CommonHeaderIconButton(
        tooltip: AppLocalizations.of(context).notifyCenter,
        onPressed: () => showNotifications(context),
        icon: Badge.count(
            count: model.unread,
            maxCount: 99,
            isLabelVisible: model.unread > 0,
            child: const Icon(Icons.notifications_none_rounded)));
  }
}

class _Refresh extends ConsumerWidget {
  const _Refresh();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(notifyProvider);
    final label = AppLocalizations.of(context).notifyCheck;
    const icon = Icon(Icons.refresh_rounded);
    return CommonHeaderIconButton(
        tooltip: label,
        onPressed:
            m.enabled && !m.refreshing ? () => m.refresh(manual: true) : null,
        icon: m.refreshing
            ? ExpressiveLoadingIndicator(
                color: Theme.of(context).colorScheme.primary,
                semanticsLabel: label,
                placeholder: icon)
            : icon);
  }
}

class NotifySettings extends ConsumerWidget {
  const NotifySettings({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final m = ref.watch(notifyProvider);
    Widget toggle(String k, String label) => ListItem.switchItem(
        title: Text(label),
        subtitle: k == 'system' && Platform.isMacOS && !m.permitted
            ? Text(l.notifyMacDenied)
            : null,
        delegate: SwitchDelegate(
            value: k == 'system' ? m.systemEnabled : m.settings[k]!,
            onChanged: k == 'system' && !m.permitted
                ? null
                : (on) => m.set(k, value: on)));
    return SettingsList(children: [
      SettingsGroup(children: [toggle('enabled', l.notifyEnabled)]),
      if (m.enabled) ...[
        SettingsGroup(children: [
          if (Platform.isAndroid || DesktopNotices.supported)
            toggle('system', l.notifySystem),
          if (Platform.isAndroid) ...[
            ListItem(
                title: Text(l.notifyPermission),
                subtitle: m.permitted ? null : Text(l.notifyDenied),
                onTap: m.systemSettings,
                trailing: const Icon(Icons.open_in_new_rounded)),
            toggle('background', l.notifyBackground),
          ],
          toggle('banners', l.notifyBanners),
        ]),
        SettingsSection(
            title: l.notifyTypes,
            child: SettingsGroup(children: [
              toggle('news', l.notifyNews),
              toggle('maintenance', l.notifyMaintenance),
              toggle('updates', l.notifyUpdates),
              toggle('promotions', l.notifyPromo)
            ])),
        SettingsGroup(children: [
          ListTile(
              title: Text(l.notifyCheck),
              subtitle: m.last == null
                  ? null
                  : Text('${l.notifyLast}\n${_date(context, m.last!)}'),
              trailing: m.refreshing
                  ? ExpressiveLoadingIndicator(
                      color: Theme.of(context).colorScheme.primary,
                      semanticsLabel: l.notifyCheck,
                      placeholder: const Icon(Icons.refresh_rounded))
                  : const Icon(Icons.refresh_rounded),
              onTap: m.refreshing ? null : () => m.refresh(manual: true)),
        ])
      ]
    ]);
  }
}

class NotificationCenter extends ConsumerStatefulWidget {
  const NotificationCenter({super.key, this.target});
  final String? target;
  @override
  ConsumerState<NotificationCenter> createState() => _NotificationCenterState();
}

class _NotificationCenterState extends ConsumerState<NotificationCenter> {
  late String? expanded = widget.target;
  @override
  void initState() {
    super.initState();
    if (widget.target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final m = ref.read(notifyProvider);
        final n = m.items.where((e) => e.id == expanded).firstOrNull;
        if (n != null) unawaited(m.mark('read', n));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(notifyProvider);
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final list = [...m.items];
    final index = list.indexWhere((n) => n.id == widget.target);
    if (index > 0) list.insert(0, list.removeAt(index));
    if (list.isEmpty) {
      return Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.notifications_none_rounded,
                    size: 48, color: colors.primary),
                const SizedBox(height: 16),
                Text(l.notifyEmpty,
                    textAlign: TextAlign.center, style: text.titleLarge),
                const SizedBox(height: 8),
                Text(l.notifyHint,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant)),
                TextButton(
                    onPressed: m.enabled && !m.refreshing
                        ? () => m.refresh(manual: true)
                        : null,
                    child: Text(l.notifyCheck)),
              ])));
    }
    final unread = m.unread;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: list.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        if (i == 0) {
          return ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: kMinInteractiveDimension),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runAlignment: WrapAlignment.center,
              spacing: 8,
              children: [
                Text(l.notifyUnreadCount(unread),
                    style: text.labelLarge
                        ?.copyWith(color: colors.onSurfaceVariant)),
                if (unread > 0)
                  TextButton.icon(
                    onPressed: () => m.mark('read'),
                    icon: const Icon(Icons.done_all_rounded),
                    label: Text(l.notifyReadAll),
                  ),
              ],
            ),
          );
        }
        final n = list[i - 1];
        final open = expanded == n.id;
        final isUnread = !m.isRead(n);
        return _NoticeCard(
          key: ValueKey(n.id),
          item: n,
          open: open,
          unread: isUnread,
          onToggle: () {
            setState(() => expanded = open ? null : n.id);
            if (!open && isUnread) unawaited(m.mark('read', n));
          },
          onHide: () => m.mark('hidden', n),
        );
      },
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    super.key,
    required this.item,
    required this.open,
    required this.unread,
    required this.onToggle,
    required this.onHide,
  });

  final Notice item;
  final bool open;
  final bool unread;
  final VoidCallback onToggle;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final foreground = unread ? colors.onSecondaryContainer : colors.onSurface;
    final secondary =
        unread ? colors.onSecondaryContainer : colors.onSurfaceVariant;

    return Material(
      color: unread ? colors.secondaryContainer : colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: open,
            button: true,
            label: unread ? l.notifyUnread : l.notifyRead,
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(_icon(item), size: 20, color: secondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: open ? null : 2,
                          overflow: open ? null : TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            color: foreground,
                            fontWeight:
                                unread ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (item.pinned)
                        Icon(Icons.push_pin_outlined,
                            size: 18, color: secondary),
                      Icon(open ? Icons.expand_less : Icons.expand_more,
                          color: secondary),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      item.message,
                      maxLines: open ? null : 2,
                      overflow: open ? null : TextOverflow.ellipsis,
                      style: open
                          ? text.bodyLarge?.copyWith(color: foreground)
                          : text.bodyMedium?.copyWith(color: secondary),
                    ),
                    const SizedBox(height: 8),
                    Text(_date(context, item.start),
                        style: text.labelMedium?.copyWith(color: secondary)),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(onPressed: onHide, child: Text(l.notifyHide)),
                  _Action(item, inside: true),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class NoticeBanner extends ConsumerWidget {
  const NoticeBanner(this.item, {super.key});
  final Notice item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final on = scheme.onTertiaryContainer;
    return Material(
        color: scheme.tertiaryContainer,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Icon(_icon(item), color: on),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(color: on))),
                    if (item.dismissible)
                      IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onPressed: () =>
                              ref.read(notifyProvider).mark('dismissed', item),
                          icon: Icon(Icons.close, color: on)),
                  ]),
                  Text(item.message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: on)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, alignment: WrapAlignment.end, children: [
                    if (item.action?['type'] != 'open_notifications')
                      TextButton(
                          style: TextButton.styleFrom(foregroundColor: on),
                          onPressed: () =>
                              showNotifications(context, target: item.id),
                          child:
                              Text(AppLocalizations.of(context).notifyCenter)),
                    _Action(item, inside: false),
                  ])
                ])));
  }
}

class _Action extends ConsumerWidget {
  const _Action(this.n, {required this.inside});
  final Notice n;
  final bool inside;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = n.action;
    final type = action?['type'];
    if (!const [
          'open_servers',
          'open_settings',
          'open_notifications',
          'refresh_subscription',
          'check_update',
          'open_url'
        ].contains(type) ||
        type == 'open_url' &&
            !NotifySources.configured.allowsAction(action!['url']) ||
        type == 'open_notifications' && inside) {
      return const SizedBox.shrink();
    }
    return FilledButton(
        onPressed: () async {
          final model = ref.read(notifyProvider);
          if (!model.items.contains(n)) return;
          unawaited(model.mark('read', n));
          final controller = globalState.appController;
          switch (type) {
            case 'open_servers':
            case 'open_settings':
              if (inside) Navigator.of(context).pop();
              controller.toPage(
                  type == 'open_servers' ? PageLabel.proxies : PageLabel.tools);
            case 'open_notifications':
              await showNotifications(context, target: n.id);
            case 'refresh_subscription':
              final profile = ref.read(currentProfileProvider);
              if (profile != null) await controller.refreshProfile(profile);
            case 'check_update':
              try {
                if (Platform.isMacOS) {
                  await macOSUpdater.checkOrInstall();
                  return;
                }
                final result = await controller.checkAppUpdate();
                if (!context.mounted) return;
                if (result == AppUpdateCheckResult.available) {
                  if (inside) Navigator.of(context).pop();
                  controller.toPage(PageLabel.dashboard);
                } else if (result == AppUpdateCheckResult.noUpdate) {
                  globalState.showNotifier(
                      AppLocalizations.of(context).checkUpdateError);
                }
              } catch (_) {
                if (context.mounted) {
                  globalState.showNotifier(
                      AppLocalizations.of(context).appUpdateCheckFailed);
                }
              }
            case 'open_url':
              await globalState.openUrl(action['url']);
          }
        },
        child: Text(action!['label']));
  }
}
