import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/traffic_format.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/widgets/profile_avatar.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart';

import 'add_profile.dart';
import 'profiles.dart';

enum _ProfileSwitcherAction { manage, add }

String _profileName(Profile? profile) {
  final label = profile?.label?.trim();
  return label != null && label.isNotEmpty ? label : profile?.serviceName ?? '';
}

class ProfileSwitcherButton extends ConsumerStatefulWidget {
  const ProfileSwitcherButton({super.key, required this.isMobile});

  final bool isMobile;

  @override
  ConsumerState<ProfileSwitcherButton> createState() =>
      _ProfileSwitcherButtonState();
}

class _ProfileSwitcherButtonState extends ConsumerState<ProfileSwitcherButton> {
  final _menu = MenuController();
  final _focusNode = FocusNode(debugLabel: 'Profile switcher');
  LocalHistoryEntry? _menuHistory;

  @override
  void dispose() {
    _closeMenuHistory();
    _focusNode.dispose();
    super.dispose();
  }

  void _openMenuHistory() {
    final route = ModalRoute.of(context);
    if (route == null) return;
    final entry = LocalHistoryEntry(
      impliesAppBarDismissal: false,
      onRemove: () {
        if (_menuHistory == null) return;
        _menuHistory = null;
        if (_menu.isOpen) _menu.close();
      },
    );
    _menuHistory = entry;
    route.addLocalHistoryEntry(entry);
  }

  void _closeMenuHistory() {
    final entry = _menuHistory;
    _menuHistory = null;
    entry?.remove();
  }

  Future<void> _handleAction(_ProfileSwitcherAction? action) async {
    if (!mounted || action == null) return;
    switch (action) {
      case _ProfileSwitcherAction.manage:
        await BaseNavigator.push<void>(
          context,
          CommonScaffold(
            title: AppLocalizations.of(context).profiles,
            body: const ProfilesView(),
          ),
        );
      case _ProfileSwitcherAction.add:
        await showAddProfileSheet(context);
    }
  }

  Future<void> _openSheet() async {
    final action = await showModalBottomSheet<_ProfileSwitcherAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      backgroundColor: context.colorScheme.surfaceContainerLow,
      builder: (context) => SafeArea(
        top: false,
        child: _ProfileSwitcherContent(
          onSelect: () => Navigator.pop(context),
          onAction: (action) => Navigator.pop(context, action),
        ),
      ),
    );
    await _handleAction(action);
  }

  Widget _trigger(
      BuildContext context, Profile? profile, VoidCallback onPressed) {
    final name = _profileName(profile);
    final colors = context.colorScheme;
    return Tooltip(
      message: name.isEmpty ? AppLocalizations.of(context).selectProfile : name,
      child: FilledButton.tonal(
        focusNode: _focusNode,
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          enabledMouseCursor: widget.isMobile ? null : SystemMouseCursors.click,
          minimumSize: const Size(48, 40),
          fixedSize: const Size(66, 40),
          padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 10, 6),
          shape: const StadiumBorder(),
          side: BorderSide.none,
          backgroundColor: colors.surfaceContainerHigh,
          foregroundColor: colors.onSurfaceVariant,
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProfileAvatar(profile: profile, size: 28),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    if (widget.isMobile) {
      return _trigger(context, profile, () => unawaited(_openSheet()));
    }
    return MenuAnchor(
      controller: _menu,
      childFocusNode: _focusNode,
      useRootOverlay: true,
      crossAxisUnconstrained: false,
      alignmentOffset: const Offset(0, 4),
      clipBehavior: Clip.antiAlias,
      onOpen: _openMenuHistory,
      onClose: _closeMenuHistory,
      style: actionMenuStyle(context).copyWith(
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        maximumSize: const WidgetStatePropertyAll(Size(344, 480)),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
        ),
      ),
      menuChildren: [
        SizedBox(
          width: 344,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 480),
            child: _ProfileSwitcherContent(
              isMobile: false,
              onSelect: _menu.close,
              onAction: (action) {
                _menu.close();
                unawaited(_handleAction(action));
              },
            ),
          ),
        ),
      ],
      builder: (context, menu, _) => _trigger(
        context,
        profile,
        () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

class _ProfileSwitcherContent extends ConsumerWidget {
  const _ProfileSwitcherContent({
    required this.onSelect,
    required this.onAction,
    this.isMobile = true,
  });

  final VoidCallback onSelect;
  final ValueChanged<_ProfileSwitcherAction> onAction;
  final bool isMobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final colors = context.colorScheme;
    final profiles = ref.watch(profilesProvider);
    final current = ref.watch(currentProfileIdProvider);
    final mouseCursor = isMobile ? null : SystemMouseCursors.click;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.profiles,
                  style: context.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => onAction(_ProfileSwitcherAction.manage),
                tooltip: strings.manageProfiles,
                style: IconButton.styleFrom(
                  enabledMouseCursor: mouseCursor,
                  foregroundColor: colors.onSurfaceVariant,
                  minimumSize: const Size.square(40),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard,
                ),
                icon: const Icon(Icons.edit_rounded),
              ),
            ],
          ),
          if (profiles.isNotEmpty) ...[
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  children: [
                    for (final (index, profile) in profiles.indexed) ...[
                      if (index > 0) const SizedBox(height: 2),
                      _ProfileRow(
                        key: ValueKey(profile.id),
                        profile: profile,
                        selected: profile.id == current,
                        first: index == 0,
                        last: index == profiles.length - 1,
                        mouseCursor: mouseCursor,
                        surfaceColor: isMobile
                            ? colors.surfaceContainerHigh
                            : colors.surfaceContainer,
                        onTap: () {
                          ref.read(currentProfileIdProvider.notifier).value =
                              profile.id;
                          onSelect();
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => onAction(_ProfileSwitcherAction.add),
            style: FilledButton.styleFrom(
              enabledMouseCursor: mouseCursor,
              minimumSize: const Size(0, 48),
              fixedSize: const Size.fromHeight(48),
              visualDensity: VisualDensity.standard,
              shape: const StadiumBorder(),
              backgroundColor: isMobile
                  ? colors.surfaceContainerHighest
                  : colors.surfaceContainerHigh,
              foregroundColor: colors.onSurface,
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              strings.addProfile,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    super.key,
    required this.profile,
    required this.selected,
    required this.first,
    required this.last,
    required this.onTap,
    required this.surfaceColor,
    this.mouseCursor,
  });

  final Profile profile;
  final bool selected;
  final bool first;
  final bool last;
  final VoidCallback onTap;
  final Color surfaceColor;
  final MouseCursor? mouseCursor;

  String? _status(BuildContext context) {
    final info = profile.subscriptionInfo;
    if (info == null) return null;
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    if (info.total > 0) {
      final used =
          formatTrafficBytes(info.upload + info.download, locale, strings);
      final total = formatTrafficBytes(info.total, locale, strings);
      return '${used.amount} ${used.unit} / ${total.amount} ${total.unit}';
    }
    if (info.expire <= 0) return null;
    final expiration = DateTime.fromMillisecondsSinceEpoch(info.expire * 1000);
    if (!expiration.isAfter(DateTime.now())) {
      return strings.subscriptionExpiredStatus;
    }
    return strings.subscriptionUntil(
      DateFormat.yMMMd(locale).format(expiration),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final name = _profileName(profile);
    final status = _status(context);
    final foreground =
        selected ? colors.onSecondaryContainer : colors.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: selected ? colors.secondaryContainer : surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? 20 : 4),
            bottom: Radius.circular(last ? 20 : 4),
          ),
        ),
        child: InkWell(
          mouseCursor: mouseCursor,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10),
            child: Row(
              children: [
                ProfileAvatar(profile: profile, isSelected: selected),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty
                            ? AppLocalizations.of(context).profile
                            : name,
                        style: context.textTheme.labelLarge
                            ?.copyWith(color: foreground),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (status != null)
                        Text(
                          status,
                          style: context.textTheme.bodySmall?.copyWith(
                            color:
                                selected ? foreground : colors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.check_rounded, color: foreground),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
