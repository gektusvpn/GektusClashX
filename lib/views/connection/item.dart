import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/process_icon.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/plugins/app.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart';

enum ConnectionRowMode { active, log }

// App icons are stable per process; cache the load future so the 2s connections
// re-poll doesn't recreate it on every rebuild — recreating reset the FutureBuilder
// to its loading state, which is what made rows show the generic icon instead of
// the app's.
final Map<String, Future<ImageProvider?>?> _packageIconCache = {};

Future<ImageProvider?>? _packageIconFuture(String process) =>
    _packageIconCache.putIfAbsent(process, () => app?.getPackageIcon(process));

class ConnectionList extends StatelessWidget {
  const ConnectionList({
    super.key,
    required this.controller,
    required this.state,
    required this.mode,
    this.onBlock,
  });

  final ScrollController controller;
  final ConnectionsState state;
  final ConnectionRowMode mode;
  final ValueChanged<String>? onBlock;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final items = state.list;
    final log = mode == ConnectionRowMode.log;
    if (items.isEmpty) {
      return NullStatus(
          label: state.query.trim().isNotEmpty || state.keywords.isNotEmpty
              ? strings.connectionsNotFound
              : log
                  ? strings.connectionsLogEmpty
                  : strings.connectionsEmpty);
    }

    return CommonScrollBar(
      controller: controller,
      child: ListView.builder(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[log ? items.length - 1 - index : index];
          return Padding(
            key: ValueKey(item.id),
            padding: const EdgeInsets.only(bottom: 2),
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Material(
                color: context.colorScheme.surfaceContainer,
                borderRadius: settingsRowRadius(index, items.length),
                clipBehavior: Clip.antiAlias,
                child: ConnectionRow(
                  connection: item,
                  mode: mode,
                  onClickKeyword: context.commonScaffoldState?.addKeyword,
                  onBlock: onBlock == null ? null : () => onBlock!(item.id),
                ),
              ),
            )),
          );
        },
      ),
    );
  }
}

class ConnectionRow extends StatelessWidget {
  const ConnectionRow({
    super.key,
    required this.connection,
    this.mode = ConnectionRowMode.active,
    this.onClickKeyword,
    this.onBlock,
  });

  final Connection connection;
  final ConnectionRowMode mode;
  final ValueChanged<String>? onClickKeyword;
  final VoidCallback? onBlock;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final meta = connection.metadata;
    final colors = context.colorScheme;
    final text = context.textTheme;
    final supporting =
        text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final isActive = mode == ConnectionRowMode.active;
    final direct = connection.outbound == 'DIRECT';
    final exit = _outboundLabel(strings);
    final origin = [
      if (meta.process.isNotEmpty) meta.process,
      meta.network.toUpperCase(),
    ].join(' · ');
    final time = isActive
        ? utils.getTimeText(
            DateTime.now().difference(connection.start).inMilliseconds, strings)
        : DateFormat.Hms().format(connection.start.toLocal());
    final destination = connection.destination.isEmpty
        ? strings.unknown
        : connection.destination;
    final outbound = Row(children: [
      Icon(direct ? Icons.arrow_forward_rounded : Icons.route_outlined,
          size: 18,
          color: colors.primary,
          semanticLabel: strings.connectionRoute),
      const SizedBox(width: 6),
      Expanded(
          child: EmojiText(exit,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelLarge?.copyWith(color: colors.primary))),
    ]);
    final transfer = Wrap(spacing: 12, runSpacing: 4, children: [
      if (connection.download != null)
        _traffic(context, strings.download, Icons.south_rounded,
            connection.download!),
      if (connection.upload != null)
        _traffic(
            context, strings.upload, Icons.north_rounded, connection.upload!),
      Text(time,
          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
    ]);

    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      onTap: () => _showDetails(context),
      child: LayoutBuilder(builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final wide = bounds.maxWidth >= 840 * scale.clamp(1, 2);
        final showIcon = bounds.maxWidth >= 350 && scale < 1.6;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
          child: Row(children: [
            if (showIcon) ...[
              _icon(context),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(destination,
                      style: text.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(origin,
                      style: supporting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (!wide) ...[outbound, transfer],
                ],
              ),
            ),
            if (wide) ...[
              const SizedBox(width: 16),
              Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      outbound,
                      if (connection.chains.length > 1)
                        EmojiText(connection.routeGroups.join(' / '),
                            style: supporting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis)
                      else if (connection.matchedRule.isNotEmpty)
                        Text(connection.matchedRule,
                            style: supporting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                    ],
                  )),
              const SizedBox(width: 16),
              Expanded(
                  flex: 3,
                  child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: transfer)),
            ],
            if (isActive && onBlock != null)
              IconButton(
                tooltip: strings.connectionClose,
                onPressed: onBlock,
                icon: const Icon(Icons.link_off_rounded),
              )
            else
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
          ]),
        );
      }),
    );
  }

  String _outboundLabel(AppLocalizations strings) =>
      switch (connection.outbound) {
        '' => strings.connectionRouteUnknown,
        'DIRECT' => strings.connectionDirect,
        final name => name,
      };

  Widget _traffic(
      BuildContext context, String label, IconData icon, num value) {
    final color = context.colorScheme.onSurfaceVariant;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 16, color: color, semanticLabel: label),
      const SizedBox(width: 2),
      Flexible(
          child: Text(TrafficValue(value: value.toInt()).show,
              style: context.textTheme.bodySmall?.copyWith(color: color))),
    ]);
  }

  Future<void> _showDetails(BuildContext context) async {
    final strings = AppLocalizations.of(context);
    final meta = connection.metadata;
    final keyword = await showDialog<String>(
      context: context,
      builder: (context) {
        Widget field(String label, String value, {String? filter}) => Row(
              children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(label,
                          style: context.textTheme.labelLarge
                              ?.copyWith(color: context.colorScheme.primary)),
                      const SizedBox(height: 4),
                      Text.rich(TextSpan(children: emojiTextSpans(value)),
                          style: context.textTheme.bodyLarge),
                    ])),
                if (filter != null && onClickKeyword != null)
                  IconButton(
                    icon: const Icon(Icons.filter_alt_outlined),
                    tooltip: strings.connectionFilter,
                    onPressed: () => Navigator.of(context).pop(filter),
                  ),
              ],
            );
        return AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.all(16),
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 500),
          title: Row(children: [
            Expanded(
                child: Text(strings.connectionDetails,
                    style: MediaQuery.textScalerOf(context).scale(16) > 20
                        ? context.textTheme.titleMedium
                        : null)),
            CloseButton(onPressed: () => Navigator.of(context).pop()),
          ]),
          content: SelectionArea(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            mainAxisSize: MainAxisSize.min,
            children: [
              field(strings.connectionProcess,
                  meta.process.isEmpty ? strings.unknown : meta.process,
                  filter: meta.process.isEmpty ? null : meta.process),
              if (meta.sourceIP.isNotEmpty)
                field(
                    strings.source,
                    Uri(
                            host: meta.sourceIP,
                            port: int.tryParse(meta.sourcePort))
                        .authority),
              field(
                  strings.connectionDestination,
                  [
                    if (connection.destination.isNotEmpty)
                      connection.destination
                    else
                      strings.unknown,
                    if (meta.host.isNotEmpty &&
                        meta.destinationIP.isNotEmpty &&
                        meta.destinationIP != meta.host)
                      meta.destinationIP,
                    meta.network.toUpperCase(),
                  ].join('\n')),
              if (connection.chains.length > 1)
                field(strings.connectionGroups,
                    connection.routeGroups.join(' / ')),
              field(strings.connectionOutbound, _outboundLabel(strings),
                  filter:
                      connection.outbound.isEmpty ? null : connection.outbound),
              if (connection.matchedRule.isNotEmpty)
                field(strings.connectionRule, connection.matchedRule),
              field(
                  strings.time,
                  DateFormat.yMMMd()
                      .add_Hms()
                      .format(connection.start.toLocal())),
              if (connection.download != null || connection.upload != null)
                field(
                    strings.traffic,
                    [
                      if (connection.download != null)
                        '${strings.download}  ${TrafficValue(value: connection.download!.toInt()).show}',
                      if (connection.upload != null)
                        '${strings.upload}  ${TrafficValue(value: connection.upload!.toInt()).show}',
                    ].join('\n')),
            ],
          )),
        );
      },
    );
    if (context.mounted && keyword != null) onClickKeyword?.call(keyword);
  }

  // The originating app's icon (rounded square, tappable to filter by process).
  // Falls back to a generic icon when the connection has no app process (system
  // traffic), the platform exposes none (desktop), or the icon can't be loaded.
  Widget _icon(BuildContext context) {
    final process = connection.metadata.process;
    Future<ImageProvider?>? future;
    if (Platform.isAndroid && process.isNotEmpty) {
      future = _packageIconFuture(process);
    } else if (Platform.isWindows) {
      future = windowsProcessIcon(connection.id);
    } else if (Platform.isLinux) {
      future = linuxProcessIcon(connection.id, process);
    }
    if (future == null) return _genericIcon(context);
    return FutureBuilder<ImageProvider?>(
      future: future,
      builder: (_, snapshot) {
        final icon = snapshot.data;
        if (icon == null) return _genericIcon(context);
        return GestureDetector(
          onTap: process.isEmpty ? null : () => onClickKeyword?.call(process),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image(
              image: icon,
              width: 40,
              height: 40,
              gaplessPlayback: true,
            ),
          ),
        );
      },
    );
  }

  Widget _genericIcon(BuildContext context) => _square(
        context,
        child: Icon(
          connection.metadata.process.isEmpty
              ? Icons.public_rounded
              : Icons.apps_rounded,
          size: 22,
          color: context.colorScheme.onSurfaceVariant,
        ),
      );

  Widget _square(BuildContext context, {required Widget child}) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.colorScheme.surfaceContainerHighest,
        ),
        alignment: Alignment.center,
        child: child,
      );
}
