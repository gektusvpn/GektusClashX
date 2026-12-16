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
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart';

import 'add_profile.dart';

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
        builder: (context, progress, _) => Column(
          children: [
            if (progress != null)
              LinearProgressIndicator(
                value: progress,
                semanticsLabel: appLocalizations.updatingSubscription,
              ),
            Expanded(
                child: _buildProfiles(suppressRowIndicators: progress != null)),
          ],
        ),
      );

  Widget _buildProfiles({required bool suppressRowIndicators}) => Consumer(
        builder: (_, ref, __) {
          final profilesSelectorState =
              ref.watch(profilesSelectorStateProvider);
          if (profilesSelectorState.profiles.isEmpty) {
            return NullStatus(
              label: appLocalizations.nullProfileDesc,
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              key: const PageStorageKey('profiles-scroll'),
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.paddingOf(context).bottom + 88,
              ),
              child: Grid(
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                crossAxisCount: profilesSelectorState.columns,
                children: [
                  for (int i = 0;
                      i < profilesSelectorState.profiles.length;
                      i++)
                    GridItem(
                      child: ProfileItem(
                        key: Key(profilesSelectorState.profiles[i].id),
                        profile: profilesSelectorState.profiles[i],
                        groupValue: profilesSelectorState.currentProfileId,
                        suppressUpdateIndicator: suppressRowIndicators,
                        onChanged: (profileId) {
                          ref.read(currentProfileIdProvider.notifier).value =
                              profileId;
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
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
  });
  final Profile profile;
  final String? groupValue;
  final void Function(String? value) onChanged;
  final bool suppressUpdateIndicator;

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
        disableBackground: false,
        body: EditProfileView(
          profile: widget.profile,
          context: context,
        ),
        title: appLocalizations.editProfile,
      ),
    );
  }

  List<Widget> _buildUrlProfileInfo(BuildContext context) {
    final subscriptionInfo = widget.profile.subscriptionInfo;

    if (subscriptionInfo == null) {
      return [
        Text(
          widget.profile.lastUpdateDate?.lastUpdateTimeDesc ?? "",
          style: context.textTheme.labelMedium?.toLight,
        ),
      ];
    }

    final isUnlimited = subscriptionInfo.total == 0;

    final expireDate = subscriptionInfo.expire > 0
        ? DateFormat('dd.MM.yyyy').format(
            DateTime.fromMillisecondsSinceEpoch(subscriptionInfo.expire * 1000))
        : "N/A";

    return [
      const SizedBox(height: 4),
      if (!isUnlimited)
        Builder(builder: (context) {
          final totalTraffic = TrafficValue(value: subscriptionInfo.total);
          final usedTrafficValue =
              subscriptionInfo.upload + subscriptionInfo.download;
          final usedTraffic = TrafficValue(value: usedTrafficValue);

          var progress = 0.0;
          if (subscriptionInfo.total > 0) {
            progress = usedTrafficValue / subscriptionInfo.total;
          }
          progress = progress.clamp(0.0, 1.0);

          Color progressColor = context.colorScheme.primary;
          if (progress > 0.9) {
            progressColor = context.colorScheme.error;
          } else if (progress > 0.7) {
            progressColor = context.colorScheme.tertiary;
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${appLocalizations.traffic} ${usedTraffic.showValue} ${usedTraffic.showUnit} / ${totalTraffic.showValue} ${totalTraffic.showUnit}',
                style: context.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  semanticsLabel: appLocalizations.traffic,
                  stopIndicatorColor: progressColor,
                  minHeight: 6,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
            ],
          );
        }),
      const SizedBox(height: 6),
      Text(
        expireDate != "N/A"
            ? '${appLocalizations.expiresOn} $expireDate'
            : appLocalizations.subscriptionUnlimited,
        style: context.textTheme.bodySmall,
      ),
      const SizedBox(height: 4),
      Text(
        '${appLocalizations.updated} ${widget.profile.lastUpdateDate?.lastUpdateTimeDesc ?? ""}',
        style: context.textTheme.labelMedium?.toLight,
      ),
    ];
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
  Widget build(BuildContext context) => CommonCard(
        isSelected: widget.profile.id == widget.groupValue,
        onPressed: _isTV
            ? null
            : () {
                widget.onChanged(widget.profile.id);
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap:
                      _isTV ? () => widget.onChanged(widget.profile.id) : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.profile.label ?? widget.profile.id,
                        style: context.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      ..._buildUrlProfileInfo(context)
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 40,
                width: 40,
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
                                semanticsLabel:
                                    appLocalizations.updatingSubscription,
                                placeholder: const Icon(Icons.more_vert),
                              ),
                      )
                    : CommonPopupBox(
                        focusNode: _menuFocusNode,
                        popup: CommonPopupMenu(
                          items: [
                            if (_isTV)
                              PopupMenuItemData(
                                icon: Icons.check_circle_outline,
                                label: appLocalizations.selectProfile,
                                selected:
                                    widget.groupValue == widget.profile.id,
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
                                _handlePushGenProfilePage(
                                    context, widget.profile.id);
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
                        targetBuilder: (open, focusNode, statesController) =>
                            Material(
                          color: _isMenuFocused
                              ? Theme.of(context).focusColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          child: IconButton(
                            focusNode: focusNode,
                            statesController: statesController,
                            onPressed: open,
                            icon: const Icon(Icons.more_vert),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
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
      builder: (_, child) {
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
