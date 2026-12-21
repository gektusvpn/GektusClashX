import 'package:flutter/material.dart';
import 'package:gektusclashx/common/common.dart';

import 'expressive_loading_indicator.dart';
import 'last_updated.dart';
import 'settings_group.dart';
import 'text.dart';

/// Keep the batch action reachable even with a long list of sources.
class UpdateList extends StatelessWidget {
  const UpdateList({
    super.key,
    required this.sections,
    required this.label,
    required this.onUpdateAll,
  });

  final List<Widget> sections;
  final String label;
  final VoidCallback? onUpdateAll;

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(child: SettingsList(children: sections)),
        SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.standard,
                  minimumSize: const Size(double.infinity, 48),
                ),
                icon: const Icon(Icons.sync_rounded),
                label: Text(label, textAlign: TextAlign.center),
                onPressed: onUpdateAll,
              ),
            ),
          ),
        ),
      ]);
}

class UpdateItem extends StatelessWidget {
  const UpdateItem({
    super.key,
    required this.name,
    required this.updated,
    required this.busy,
    required this.onUpdate,
    this.enabled = true,
    this.badge,
    this.badgeDescription,
    this.details,
    this.onTap,
  });

  final String name;
  final DateTime? updated;
  final bool busy;
  final bool enabled;
  final VoidCallback? onUpdate;
  final String? badge;
  final String? badgeDescription;
  final Widget? details;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sync = '${appLocalizations.sync} $name';
    const icon = Icon(Icons.sync_rounded);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 4),
      title: Text.rich(TextSpan(children: [
        ...emojiTextSpans(name,
            style:
                theme.textTheme.titleMedium?.copyWith(color: colors.onSurface)),
        if (badge case final text?) ...[
          const TextSpan(text: '  '),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Tooltip(
              message: badgeDescription ?? '',
              excludeFromSemantics: true,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                    color: colors.surfaceContainerHighest,
                    shape: const StadiumBorder()),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Text(text,
                      // The WidgetSpan scales with the surrounding title.
                      textScaler: TextScaler.noScaling,
                      semanticsLabel: badgeDescription,
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: colors.onSurfaceVariant)),
                ),
              ),
            ),
          ),
        ],
      ])),
      subtitle: updated == null && details == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                if (updated case final date?)
                  LastUpdated(date, color: colors.onSurfaceVariant),
                if (details case final detail?) detail,
              ],
            ),
      trailing: busy || onUpdate != null
          ? SizedBox.square(
              dimension: 48,
              child: Center(
                child: busy
                    ? ExpressiveLoadingIndicator(
                        color: colors.primary,
                        semanticsLabel: sync,
                        placeholder: icon,
                      )
                    : IconButton.filledTonal(
                        style: IconButton.styleFrom(
                            visualDensity: VisualDensity.standard),
                        tooltip: sync,
                        onPressed: enabled ? onUpdate : null,
                        icon: icon),
              ),
            )
          : null,
    );
  }
}
