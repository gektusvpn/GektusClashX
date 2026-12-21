import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/plugins/app.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/settings_group.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class AccessView extends ConsumerStatefulWidget {
  const AccessView({super.key});

  @override
  ConsumerState<AccessView> createState() => _AccessViewState();
}

class _AccessViewState extends ConsumerState<AccessView> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _scrollController = ScrollController();
  final _loadCompleter = Completer();

  bool _isTV = false;
  // On Android TV the search field is read-only until the user presses OK, so a
  // D-pad focus only highlights it (no keyboard) and the remote can move on. OK
  // switches to editing and raises the IME; submitting drops back to read-only.
  bool _searchEditing = false;
  String _query = '';
  bool _showSystem = false;
  bool _showNoInternet = false;
  bool _enabled = false;
  AccessControlMode _mode = AccessControlMode.rejectSelected;

  late Set<String> _selectedSet;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final ac = ref.read(vpnSettingProvider).accessControl;
    _mode = ac.mode;
    _selectedSet = Set.from(ac.currentList);
    _enabled = ac.enable;
    _showSystem = !ac.isFilterSystemApp;
    _showNoInternet = !ac.isFilterNonInternetApp;
    _loadCompleter.complete(globalState.appController.getPackages());
    system.isAndroidTV.then((value) {
      if (mounted && value) setState(() => _isTV = value);
    });
    _searchFocusNode.addListener(_onSearchFocusChange);
    _searchFocusNode.onKeyEvent = _onSearchKey;
  }

  void _onSearchFocusChange() {
    // Leaving the field (D-pad away / Back closing the IME) returns it to
    // read-only so the next focus doesn't reopen the keyboard.
    if (!_searchFocusNode.hasFocus && _searchEditing) {
      setState(() => _searchEditing = false);
    }
  }

  KeyEventResult _onSearchKey(FocusNode node, KeyEvent event) {
    if (!_isTV || _searchEditing || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    // OK / center on the remote begins editing and raises the keyboard.
    if (event.logicalKey == LogicalKeyboardKey.select ||
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.gameButtonA) {
      setState(() => _searchEditing = true);
      SystemChannels.textInput.invokeMethod('TextInput.show');
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _persist() {
    if (!_dirty) return;
    final notifier = ref.read(vpnSettingProvider.notifier);
    notifier.updateState(
      (state) => state.copyWith.accessControl(
        enable: _enabled,
        acceptList: _mode == AccessControlMode.acceptSelected
            ? _selectedSet.toList()
            : [],
        rejectList: _mode == AccessControlMode.rejectSelected
            ? _selectedSet.toList()
            : [],
        mode: _mode,
        isFilterSystemApp: !_showSystem,
        isFilterNonInternetApp: !_showNoInternet,
      ),
    );
  }

  void _toggleApp(String pkg) {
    setState(() {
      _dirty = true;
      if (_selectedSet.contains(pkg)) {
        _selectedSet.remove(pkg);
      } else {
        _selectedSet.add(pkg);
      }
    });
  }

  void _switchMode() {
    setState(() {
      _dirty = true;
      _mode = _mode == AccessControlMode.acceptSelected
          ? AccessControlMode.rejectSelected
          : AccessControlMode.acceptSelected;
      _selectedSet.clear();
    });
  }

  List<Package> _filter(List<Package> packages) {
    final q = _query.toLowerCase();
    return packages.where((p) {
      if (!_showSystem && p.system) return false;
      if (!_showNoInternet && !p.internet) return false;
      if (q.isNotEmpty &&
          !p.label.toLowerCase().contains(q) &&
          !p.packageName.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final sa = _selectedSet.contains(a.packageName) ? 0 : 1;
        final sb = _selectedSet.contains(b.packageName) ? 0 : 1;
        final c = sa.compareTo(sb);
        return c != 0 ? c : a.label.compareTo(b.label);
      });
  }

  void _showModeHelp() {
    final appLocale = AppLocalizations.of(context);
    final title = _mode == AccessControlMode.acceptSelected
        ? appLocale.includeInVpn
        : appLocale.excludeFromVpn;
    final desc = _mode == AccessControlMode.acceptSelected
        ? appLocale.whitelistModeDesc
        : appLocale.blacklistModeDesc;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(desc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packages = ref.watch(packagesProvider);
    final filtered = _filter(packages);
    final appLocale = AppLocalizations.of(context);
    final isWhitelist = _mode == AccessControlMode.acceptSelected;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _persist();
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        ProfilePreferenceSwitch(
                          title: appLocale.appAccessControl,
                          description: !_enabled
                              ? appLocale.accessControlDesc
                              : isWhitelist
                                  ? appLocale.accessControlAllowDesc
                                  : appLocale.accessControlNotAllowDesc,
                          value: _enabled,
                          onChanged: (v) => setState(() {
                            _enabled = v;
                            _dirty = true;
                          }),
                        ),
                        GestureDetector(
                          excludeFromSemantics: true,
                          onLongPress: _showModeHelp,
                          child: SettingsChoices<AccessControlMode>(
                            value: _mode,
                            labels: {
                              AccessControlMode.acceptSelected:
                                  appLocale.includeInVpn,
                              AccessControlMode.rejectSelected:
                                  appLocale.excludeFromVpn,
                            },
                            icons: const {
                              AccessControlMode.acceptSelected:
                                  Icons.add_circle_outline_rounded,
                              AccessControlMode.rejectSelected:
                                  Icons.remove_circle_outline_rounded,
                            },
                            onChanged: (mode) {
                              if (mode != _mode) _switchMode();
                            },
                          ),
                        ),
                      ]),
                ),
              ),
              PinnedHeaderSliver(
                child: Material(
                  color: context.colorScheme.surface,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      // TV: read-only until OK is pressed, so a D-pad focus
                      // doesn't trap the user behind the keyboard.
                      readOnly: _isTV && !_searchEditing,
                      onSubmitted: (_) {
                        if (_isTV) setState(() => _searchEditing = false);
                      },
                      decoration: InputDecoration(
                        hintText: appLocale.search,
                        prefixIcon: const Icon(Icons.search, size: 20),
                        filled: true,
                        fillColor: context.colorScheme.surfaceContainerHigh,
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 12),
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: MaterialLocalizations.of(context)
                                    .clearButtonTooltip,
                                icon: const Icon(Icons.clear_rounded, size: 20),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                  child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.android),
                      tooltip: appLocale.systemApp,
                      isSelected: _showSystem,
                      onPressed: () => setState(() {
                        _showSystem = !_showSystem;
                        _dirty = true;
                      }),
                    ),
                    IconButton(
                      icon: const Icon(Icons.wifi_off),
                      tooltip: appLocale.noNetworkApp,
                      isSelected: _showNoInternet,
                      onPressed: () => setState(() {
                        _showNoInternet = !_showNoInternet;
                        _dirty = true;
                      }),
                    ),
                    IconButton(
                      tooltip: appLocale.mode,
                      icon: const Icon(Icons.help_outline_rounded),
                      onPressed: _showModeHelp,
                    ),
                    const Spacer(),
                    if (_selectedSet.isNotEmpty)
                      Flexible(
                          child: TextButton.icon(
                        icon: Icon(Icons.clear_all,
                            size: 18,
                            semanticLabel: MaterialLocalizations.of(context)
                                .deleteButtonTooltip),
                        label: Text('${_selectedSet.length}'),
                        onPressed: () => setState(() {
                          _selectedSet.clear();
                          _dirty = true;
                        }),
                      )),
                  ],
                ),
              )),
              FutureBuilder(
                future: _loadCompleter.future,
                builder: (_, snap) {
                  if (snap.connectionState != ConnectionState.done ||
                      filtered.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: snap.connectionState != ConnectionState.done
                            ? ExpressiveLoadingIndicator.page(context,
                                semanticsLabel: appLocale.appAccessControl)
                            : Text(appLocale.noData,
                                style: context.textTheme.bodyLarge),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.builder(
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final pkg = filtered[i];
                        final selected = _selectedSet.contains(pkg.packageName);
                        return Padding(
                          key: ValueKey(pkg.packageName),
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Material(
                            color: selected && _enabled
                                ? context.colorScheme.secondaryContainer
                                : context.colorScheme.surfaceContainerHigh,
                            borderRadius: settingsRowRadius(i, filtered.length),
                            clipBehavior: Clip.antiAlias,
                            child: _AppTile(
                              package: pkg,
                              selected: selected,
                              onTap: () => _toggleApp(pkg.packageName),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.package,
    required this.selected,
    required this.onTap,
  });

  final Package package;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
        value: selected,
        onChanged: (_) => onTap(),
        title:
            Text(package.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(package.packageName,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        secondary: SizedBox.square(
          dimension: 40,
          child: FutureBuilder<ImageProvider?>(
            future: app?.getPackageIcon(package.packageName),
            builder: (_, snap) => snap.data == null
                ? const Icon(Icons.apps_rounded)
                : Image(image: snap.data!, gaplessPlayback: true),
          ),
        ),
      );
}
