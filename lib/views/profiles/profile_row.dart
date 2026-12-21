import 'package:flutter/material.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/widgets/card.dart';
import 'package:gektusclashx/widgets/last_updated.dart';
import 'package:gektusclashx/widgets/profile_avatar.dart';
import 'package:gektusclashx/widgets/settings_group.dart';

/// Shared by the quick picker and profile management. Only the two-column
/// management grid uses standalone cards.
class ProfileRow extends StatelessWidget {
  const ProfileRow({
    super.key,
    required this.profile,
    required this.name,
    required this.selected,
    required this.onTap,
    required this.groupRadius,
    this.surfaceColor,
    this.trailing,
    this.focusable = true,
  });

  final Profile profile;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  final BorderRadius? groupRadius;
  final Color? surfaceColor;
  final Widget? trailing;
  final bool focusable;

  String? get _warning {
    final info = profile.subscriptionInfo;
    if (info == null) return null;
    if (info.expire > 0 &&
        info.expire <= DateTime.now().millisecondsSinceEpoch ~/ 1000) {
      return appLocalizations.subscriptionExpired;
    }
    if (info.total > 0 && info.upload + info.download >= info.total) {
      return appLocalizations.trafficExhausted;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final foreground =
        selected ? colors.onSecondaryContainer : colors.onSurface;
    final picker = trailing == null;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    final warning = _warning;
    final content = Padding(
      padding: picker
          ? const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10)
          : const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
      child: Row(
        crossAxisAlignment: warning != null || largeText
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          ProfileAvatar(profile: profile, isSelected: selected),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: picker ? 2 : 4,
            children: [
              Text(
                name,
                style: (picker
                        ? context.textTheme.labelLarge
                        : context.textTheme.titleMedium)
                    ?.copyWith(
                        color: foreground,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500),
                maxLines: largeText ? 3 : 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (profile.lastUpdateDate case final updated?)
                LastUpdated(updated,
                    compact: picker,
                    color: selected ? foreground : colors.onSurfaceVariant),
              if (warning != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(warning,
                        style: context.textTheme.labelMedium
                            ?.copyWith(color: colors.onErrorContainer)),
                  ),
                ),
            ],
          )),
          AnimatedSwitcher(
            duration: settingsEffectsDuration(context),
            switchInCurve: settingsEffectsCurve,
            child: selected
                ? Icon(Icons.check_rounded, size: 24, color: foreground)
                : const SizedBox.square(dimension: 24),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );

    if (groupRadius == null) {
      return Semantics(
        selected: selected,
        child: CommonCard(
            type: CommonCardType.filled,
            radius: 20,
            isSelected: selected,
            mouseCursor: SystemMouseCursors.click,
            onPressed: focusable ? onTap : null,
            child: focusable
                ? content
                : GestureDetector(onTap: onTap, child: content)),
      );
    }
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? colors.secondaryContainer
            : surfaceColor ?? colors.surfaceContainerHigh,
        clipBehavior: Clip.antiAlias,
        borderRadius: groupRadius,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          canRequestFocus: focusable,
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}
