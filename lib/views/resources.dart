import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/traffic_format.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/update_list.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:path/path.dart' hide context;

@immutable
class GeoItem {
  const GeoItem({
    required this.label,
    required this.key,
    required this.fileName,
    required this.geoType,
  });
  final String label;
  final String key;
  final String fileName;
  final String geoType;
}

class ResourcesView extends ConsumerStatefulWidget {
  const ResourcesView({super.key});

  @override
  ConsumerState<ResourcesView> createState() => _ResourcesViewState();
}

const _geoItems = [
  GeoItem(
      label: 'GeoIP', fileName: geoIpFileName, key: 'geoip', geoType: 'GeoIp'),
  GeoItem(
      label: 'GeoSite',
      fileName: geoSiteFileName,
      key: 'geosite',
      geoType: 'GeoSite'),
  GeoItem(label: 'MMDB', fileName: mmdbFileName, key: 'mmdb', geoType: 'MMDB'),
  GeoItem(label: 'ASN', fileName: asnFileName, key: 'asn', geoType: 'ASN'),
];

// Read a profile once for all four rows, including after a subscription refresh.
final _geoUrls = FutureProvider.autoDispose<Map<String, String>>((ref) async {
  final (id, _) = ref.watch(currentProfileProvider
      .select((profile) => (profile?.id, profile?.lastUpdateDate)));
  final defaults = ref.watch(patchClashConfigProvider.select((c) => c.geoXUrl));
  final urls = defaults.toJson().cast<String, String>();
  if (id == null) return urls;
  try {
    final config = await globalState.getProfileConfig(id);
    final values = config['geox-url'];
    if (values is Map) {
      for (final item in _geoItems) {
        final alias = switch (item.key) {
          'geoip' => 'geo-ip',
          'geosite' => 'geo-site',
          _ => item.key,
        };
        final url = values[item.key] ?? values[alias];
        if (url is String && url.isNotEmpty) urls[item.key] = url;
      }
    }
  } catch (_) {
    // A profile may be unavailable during the initial download.
  }
  return urls;
});

final _geoInfo =
    FutureProvider.autoDispose.family<FileInfo?, String>((ref, name) async {
  final stat = await FileStat.stat(join(await appPath.homeDirPath, name));
  if (stat.type != FileSystemEntityType.file) return null;
  return FileInfo(size: stat.size, lastModified: stat.modified);
});

class _ResourcesViewState extends ConsumerState<ResourcesView> {
  bool _updatingAll = false;
  final _updating = <String>{};

  Future<void> _update([GeoItem? only]) async {
    if (_updatingAll ||
        (only == null
            ? _updating.isNotEmpty
            : _updating.contains(only.fileName))) {
      return;
    }
    final items = only == null ? _geoItems : [only];
    final errors = <String>[];
    _updatingAll = only == null;
    for (final item in items) {
      if (mounted) setState(() => _updating.add(item.fileName));
      try {
        final error = await clashCore.updateGeoData(
            UpdateGeoDataParams(geoType: item.geoType, geoName: item.fileName));
        if (error.isNotEmpty) errors.add('${item.label}: $error');
      } catch (error) {
        errors.add('${item.label}: $error');
      } finally {
        if (mounted) {
          ref.invalidate(_geoInfo(item.fileName));
          setState(() => _updating.remove(item.fileName));
        }
      }
    }
    if (!mounted) return;
    if (_updatingAll) setState(() => _updatingAll = false);
    if (errors.isNotEmpty) {
      await globalState.showMessage(
        title: appLocalizations.errorTitle,
        message: TextSpan(text: errors.join('\n')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => UpdateList(
        label: AppLocalizations.of(context).updateAllGeoData,
        onUpdateAll: _updatingAll || _updating.isNotEmpty ? null : _update,
        sections: [
          SettingsGroup(children: [
            for (final item in _geoItems)
              GeoDataListItem(
                geoItem: item,
                busy: _updating.contains(item.fileName),
                onUpdate: () => _update(item),
                enabled: !_updatingAll,
              ),
          ]),
        ],
      );
}

class GeoDataListItem extends ConsumerStatefulWidget {
  const GeoDataListItem({
    super.key,
    required this.geoItem,
    required this.busy,
    required this.enabled,
    required this.onUpdate,
  });

  final GeoItem geoItem;
  final bool busy;
  final bool enabled;
  final VoidCallback onUpdate;

  @override
  ConsumerState<GeoDataListItem> createState() => _GeoDataListItemState();
}

class _GeoDataListItemState extends ConsumerState<GeoDataListItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.geoItem;
    final info = ref.watch(_geoInfo(item.fileName)).valueOrNull;
    final size = info == null
        ? null
        : formatTrafficBytes(
            info.size,
            Localizations.localeOf(context).toString(),
            AppLocalizations.of(context));
    final url = ref.watch(_geoUrls).valueOrNull?[item.key];
    final host = url == null ? null : Uri.tryParse(url)?.host;
    final expandable = host != null && host.isNotEmpty && host != url;
    final style = context.textTheme.bodyMedium
        ?.copyWith(color: context.colorScheme.onSurfaceVariant);
    return UpdateItem(
      name: item.label,
      badge: size == null ? null : '${size.amount} ${size.unit}',
      updated: info?.lastModified,
      busy: widget.busy,
      enabled: widget.enabled,
      onUpdate: widget.onUpdate,
      onTap: expandable ? () => setState(() => _expanded = !_expanded) : null,
      details: url == null
          ? null
          : Semantics(
              expanded: expandable ? _expanded : null,
              child: Row(children: [
                Flexible(
                    child: _expanded || !expandable
                        ? SelectableText(url, style: style)
                        : Text(host,
                            style: style,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis)),
                if (expandable)
                  Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                      size: 18, color: context.colorScheme.onSurfaceVariant),
              ]),
            ),
    );
  }
}

class UpdateGeoUrlFormDialog extends StatefulWidget {
  const UpdateGeoUrlFormDialog(
      {super.key, required this.title, required this.url, this.defaultValue});
  final String title;
  final String url;
  final String? defaultValue;

  @override
  State<UpdateGeoUrlFormDialog> createState() => _UpdateGeoUrlFormDialogState();
}

class _UpdateGeoUrlFormDialogState extends State<UpdateGeoUrlFormDialog> {
  late TextEditingController urlController;

  @override
  void initState() {
    super.initState();
    urlController = TextEditingController(text: widget.url);
  }

  Future<void> _handleReset() async {
    if (widget.defaultValue == null) {
      return;
    }
    Navigator.of(context).pop<String>(widget.defaultValue);
  }

  Future<void> _handleUpdate() async {
    final url = urlController.value.text;
    if (url.isEmpty) return;
    Navigator.of(context).pop<String>(url);
  }

  @override
  Widget build(BuildContext context) => CommonDialog(
        title: widget.title,
        actions: [
          if (widget.defaultValue != null &&
              urlController.value.text != widget.defaultValue) ...[
            TextButton(
              onPressed: _handleReset,
              child: Text(appLocalizations.reset),
            ),
            const SizedBox(
              width: 4,
            ),
          ],
          TextButton(
            onPressed: _handleUpdate,
            child: Text(appLocalizations.submit),
          )
        ],
        child: Wrap(
          runSpacing: 16,
          children: [
            TextField(
              maxLines: 5,
              minLines: 1,
              controller: urlController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      );
}
