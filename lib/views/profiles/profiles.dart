import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart' hide Action;
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/profiles/edit_profile.dart';
import 'package:gektusclashx/views/profiles/override_profile.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/progress_theme.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';

import 'add_profile.dart';
import 'profile_row.dart';

class ProfilesView extends StatefulWidget {
  const ProfilesView({super.key});

  @override
  State<ProfilesView> createState() => _ProfilesViewState();
}

class _ProfilesViewState extends State<ProfilesView> with PageMixin {
  Function? applyConfigDebounce;
  final _batchProgress = ValueNotifier<double?>(null);

  @override
  void initState() {
    super.initState();
    initPageState();
  }

  @override
  void dispose() {
    _batchProgress.dispose();
    super.dispose();
  }

  Future<void> _updateProfiles() async {
    if (_batchProgress.value != null) return;
    final profiles = globalState.config.profiles
        .where(
            (profile) => profile.type == ProfileType.url && !profile.isUpdating)
        .toList();
    if (profiles.isEmpty) return;

    final titleMedium = context.textTheme.titleMedium;
    final controller = globalState.appController;
    final messages = <String>[];
    var completed = 0;
    _batchProgress.value = 0;
    try {
      await Future.wait(profiles.map((profile) async {
        try {
          await controller.updateProfile(profile);
        } catch (e) {
          messages.add(
              '${profile.label ?? profile.id}: ${controller.profileErrorMessage(e)}\n');
        } finally {
          completed++;
          if (mounted) _batchProgress.value = completed / profiles.length;
        }
      }));
    } finally {
      if (mounted) _batchProgress.value = null;
    }
    if (mounted && messages.isNotEmpty) {
      globalState.showMessage(
        title: appLocalizations.tip,
        message: TextSpan(
          children: [
            for (final message in messages)
              TextSpan(text: message, style: titleMedium)
          ],
        ),
      );
    }
  }

  @override
  List<Widget> get actions => [
        ValueListenableBuilder<double?>(
          valueListenable: _batchProgress,
          builder: (context, progress, _) => CommonHeaderIconButton(
            tooltip: appLocalizations.sync,
            onPressed: progress == null ? _updateProfiles : null,
            icon: const Icon(Icons.sync),
          ),
        ),
        CommonHeaderIconButton(
          tooltip: appLocalizations.profilesSort,
          onPressed: () {
            final profiles = globalState.config.profiles;
            showSheet(
              context: context,
              builder: (_, type) => ReorderableProfilesSheet(
                type: type,
                profiles: profiles,
              ),
            );
          },
          icon: const Icon(Icons.sort),
          iconSize: 26,
        ),
      ];

  @override
  Widget? get floatingActionButton => FloatingActionButton(
        heroTag: null,
        tooltip: appLocalizations.addProfile,
        onPressed: () => unawaited(showAddProfileSheet(context)),
        child: const Icon(
          Icons.add,
        ),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double?>(
        valueListenable: _batchProgress,
        builder: (context, progress, _) => RefreshProgressOverlay(
          active: progress != null,
          value: progress,
          semanticsLabel: appLocalizations.updatingSubscription,
          child: _buildProfiles(suppressRowIndicators: progress != null),
        ),
      );

  Widget _buildProfiles({required bool suppressRowIndicators}) => Consumer(
        builder: (_, ref, __) {
          final profiles = ref.watch(profilesProvider);
          final current = ref.watch(currentProfileIdProvider);
          if (profiles.isEmpty) {
            return NullStatus(
              label: appLocalizations.nullProfileDesc,
            );
          }
          return LayoutBuilder(builder: (_, constraints) {
            final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
            final twoColumns = profiles.length > 1 &&
                constraints.maxWidth >= 840 &&
                !largeText;
            return SingleChildScrollView(
              key: const PageStorageKey('profiles-scroll'),
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, MediaQuery.paddingOf(context).bottom + 88),
              child: Center(
                  child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: twoColumns ? 1040 : 640),
                child: Grid(
                  mainAxisSpacing: twoColumns ? 12 : 2,
                  crossAxisSpacing: 16,
                  crossAxisCount: twoColumns ? 2 : 1,
                  children: [
                    for (final (index, profile) in profiles.indexed)
                      GridItem(
                        child: ProfileItem(
                          key: ValueKey(profile.id),
                          profile: profile,
                          groupRadius: twoColumns
                              ? null
                              : settingsRowRadius(index, profiles.length),
                          groupValue: current,
                          suppressUpdateIndicator: suppressRowIndicators,
                          onChanged: (profileId) {
                            ref.read(currentProfileIdProvider.notifier).value =
                                profileId;
                          },
                        ),
                      ),
                  ],
                ),
              )),
            );
          });
        },
      );
}

class ProfileItem extends StatefulWidget {
  const ProfileItem({
    super.key,
    required this.profile,
    required this.groupValue,
    required this.onChanged,
    this.suppressUpdateIndicator = false,
    this.groupRadius,
  });
  final Profile profile;
  final String? groupValue;
  final void Function(String? value) onChanged;
  final bool suppressUpdateIndicator;
  final BorderRadius? groupRadius;

  @override
  State<ProfileItem> createState() => _ProfileItemState();
}

class _ProfileItemState extends State<ProfileItem> {
  final FocusNode _menuFocusNode = FocusNode();
  bool _isMenuFocused = false;
  bool _isTV = false;

  @override
  void initState() {
    super.initState();
    _checkIfTV();
    _menuFocusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isMenuFocused = _menuFocusNode.hasFocus;
        });
      }
    });
  }

  Future<void> _checkIfTV() async {
    final isTV = await system.isAndroidTV;
    if (mounted) {
      setState(() {
        _isTV = isTV;
      });
    }
  }

  @override
  void dispose() {
    _menuFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleDeleteProfile(BuildContext context) async {
    final res = await globalState.showMessage(
      title: appLocalizations.tip,
      message: TextSpan(
        text: appLocalizations.deleteTip(appLocalizations.profile),
      ),
    );
    if (res != true) {
      return;
    }
    await globalState.appController.deleteProfile(widget.profile.id);
  }

  Future<void> updateProfile() async {
    if (widget.profile.type == ProfileType.file) return;
    await globalState.appController.refreshProfile(widget.profile);
  }

  void _handleShowEditExtendPage(BuildContext context) {
    showExtend(
      context,
      builder: (_, type) => AdaptiveSheetScaffold(
        type: type,
        body: EditProfileView(
          profile: widget.profile,
          context: context,
        ),
        title: appLocalizations.editProfile,
      ),
    );
  }

  Future<void> _handleExportFile(BuildContext context) async {
    final commonScaffoldState = context.commonScaffoldState;
    final res = await commonScaffoldState?.loadingRun<bool>(
      () async {
        final file = await widget.profile.getFile();
        final value = await picker.saveFile(
          widget.profile.label ?? widget.profile.id,
          file.readAsBytesSync(),
        );
        if (value == null) return false;
        return true;
      },
      title: appLocalizations.tip,
    );
    if (res == true && context.mounted) {
      context.showNotifier(appLocalizations.exportSuccess);
    }
  }

  void _handlePushGenProfilePage(BuildContext context, String id) {
    final overrideProfileView = OverrideProfileView(
      profileId: id,
    );
    BaseNavigator.modal(
      context,
      overrideProfileView,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.profile.id == widget.groupValue;
    final name = widget.profile.label ?? widget.profile.id;
    return ProfileRow(
      profile: widget.profile,
      name: name,
      selected: selected,
      groupRadius: widget.groupRadius,
      focusable: !_isTV,
      onTap: () => widget.onChanged(widget.profile.id),
      trailing: SizedBox.square(
        dimension: 48,
        child: widget.profile.isUpdating
            ? Center(
                child: widget.suppressUpdateIndicator
                    ? const IconButton(
                        onPressed: null,
                        icon: Icon(Icons.more_vert),
                      )
                    : ExpressiveLoadingIndicator(
                        color: widget.profile.id == widget.groupValue
                            ? context.colorScheme.onSecondaryContainer
                            : context.colorScheme.onSurface,
                        semanticsLabel: appLocalizations.updatingSubscription,
                        placeholder: const Icon(Icons.more_vert),
                      ),
              )
            : CommonPopupBox(
                focusNode: _menuFocusNode,
                popup: CommonPopupMenu(
                  items: [
                    if (_isTV)
                      PopupMenuItemData(
                        icon: Icons.check_rounded,
                        label: appLocalizations.selectProfile,
                        selected: widget.groupValue == widget.profile.id,
                        onPressed: () {
                          widget.onChanged(widget.profile.id);
                        },
                      ),
                    PopupMenuItemData(
                      icon: Icons.edit_outlined,
                      label: appLocalizations.edit,
                      onPressed: () {
                        _handleShowEditExtendPage(context);
                      },
                    ),
                    if (widget.profile.type == ProfileType.url) ...[
                      PopupMenuItemData(
                        icon: Icons.sync_alt_sharp,
                        label: appLocalizations.sync,
                        onPressed: updateProfile,
                      ),
                    ],
                    PopupMenuItemData(
                      icon: Icons.extension_outlined,
                      label: appLocalizations.override,
                      onPressed: () {
                        _handlePushGenProfilePage(context, widget.profile.id);
                      },
                    ),
                    PopupMenuItemData(
                      icon: Icons.file_copy_outlined,
                      label: appLocalizations.exportFile,
                      onPressed: () {
                        _handleExportFile(context);
                      },
                    ),
                    PopupMenuItemData(
                      icon: Icons.delete_outlined,
                      label: appLocalizations.delete,
                      onPressed: () {
                        _handleDeleteProfile(context);
                      },
                    ),
                  ],
                ),
                targetBuilder: (open, focusNode, statesController) => Material(
                  color: _isMenuFocused
                      ? Theme.of(context).focusColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  child: IconButton(
                    tooltip: appLocalizations.profileActions(name),
                    focusNode: focusNode,
                    statesController: statesController,
                    onPressed: open,
                    icon: const Icon(Icons.more_vert),
                  ),
                ),
              ),
      ),
    );
  }
}

class ReorderableProfilesSheet extends StatefulWidget {
  const ReorderableProfilesSheet({
    super.key,
    required this.profiles,
    required this.type,
  });
  final List<Profile> profiles;
  final SheetType type;

  @override
  State<ReorderableProfilesSheet> createState() =>
      _ReorderableProfilesSheetState();
}

class _ReorderableProfilesSheetState extends State<ReorderableProfilesSheet> {
  late List<Profile> profiles;

  @override
  void initState() {
    super.initState();
    profiles = List.from(widget.profiles);
  }

  Widget proxyDecorator(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    final profile = profiles[index];
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child!;
        final animValue = Curves.easeInOut.transform(animation.value);
        final scale = lerpDouble(1, 1.02, animValue)!;
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: Container(
        key: Key(profile.id),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: CommonCard(
          type: CommonCardType.filled,
          child: ListTile(
            contentPadding: const EdgeInsets.only(
              right: 44,
              left: 16,
            ),
            title: Text(profile.label ?? profile.id),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AdaptiveSheetScaffold(
        type: widget.type,
        actions: [
          IconButton(
            tooltip: appLocalizations.save,
            onPressed: () {
              Navigator.of(context).pop();
              globalState.appController.setProfiles(profiles);
            },
            icon: const Icon(
              Icons.save,
            ),
          )
        ],
        body: Padding(
          padding: const EdgeInsets.only(
            bottom: 32,
            top: 16,
          ),
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
            ),
            proxyDecorator: proxyDecorator,
            onReorder: (oldIndex, newIndex) {
              setState(() {
                if (oldIndex < newIndex) {
                  newIndex -= 1;
                }
                final profile = profiles.removeAt(oldIndex);
                profiles.insert(newIndex, profile);
              });
            },
            itemBuilder: (_, index) {
              final profile = profiles[index];
              return Container(
                key: Key(profile.id),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: CommonCard(
                  type: CommonCardType.filled,
                  child: ListTile(
                    contentPadding: const EdgeInsets.only(
                      right: 16,
                      left: 16,
                    ),
                    title: Text(profile.label ?? profile.id),
                    trailing: ReorderableDragStartListener(
                      index: index,
                      child: const Icon(Icons.drag_handle),
                    ),
                  ),
                ),
              );
            },
            itemCount: profiles.length,
          ),
        ),
        title: appLocalizations.profilesSort,
      );
}
