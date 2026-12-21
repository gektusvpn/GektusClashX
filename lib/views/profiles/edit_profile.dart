import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:gektusclashx/clash/clash.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/pages/editor.dart';
import 'package:gektusclashx/pages/editor_window.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EditProfileView extends StatefulWidget {
  const EditProfileView({
    super.key,
    required this.context,
    required this.profile,
  });
  final Profile profile;
  final BuildContext context;

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  late TextEditingController labelController;
  late TextEditingController urlController;
  late TextEditingController autoUpdateDurationController;
  late bool autoUpdate;
  late final FocusNode _labelFocus;
  late final FocusNode _urlFocus;
  late final FocusNode _intervalFocus;
  bool _isAndroidTV = false;
  String? rawText;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final fileInfoNotifier = ValueNotifier<FileInfo?>(null);
  Uint8List? fileData;

  Profile get profile => widget.profile;

  @override
  void initState() {
    super.initState();
    _labelFocus = FocusNode(onKeyEvent: _handleFieldNavigation);
    _urlFocus = FocusNode(onKeyEvent: _handleFieldNavigation);
    _intervalFocus = FocusNode(onKeyEvent: _handleFieldNavigation);
    unawaited(system.isAndroidTV.then((isTV) {
      if (mounted && _isAndroidTV != isTV) {
        setState(() => _isAndroidTV = isTV);
      }
    }));
    labelController = TextEditingController(text: widget.profile.label);
    urlController = TextEditingController(text: widget.profile.url);
    autoUpdate = widget.profile.autoUpdate;
    autoUpdateDurationController = TextEditingController(
      text: widget.profile.autoUpdateDuration.inMinutes.toString(),
    );
    appPath.getProfilePath(widget.profile.id).then((path) async {
      final info = await _getFileInfo(path);
      if (mounted) fileInfoNotifier.value = info;
    });
  }

  KeyEventResult _handleFieldNavigation(FocusNode node, KeyEvent event) {
    if (!_isAndroidTV || (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    // After dismissing the TV keyboard, Up/Down should leave the field rather
    // than moving its caret. Left/Right remain available for editing text.
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => TraversalDirection.up,
      LogicalKeyboardKey.arrowDown => TraversalDirection.down,
      _ => null,
    };
    if (direction != null && node.focusInDirection(direction)) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _labelFocus.dispose();
    _urlFocus.dispose();
    _intervalFocus.dispose();
    labelController.dispose();
    urlController.dispose();
    autoUpdateDurationController.dispose();
    fileInfoNotifier.dispose();
    super.dispose();
  }

  Future<void> _handleConfirm() async {
    if (!_formKey.currentState!.validate()) return;
    final appController = globalState.appController;
    var profile = this.profile.copyWith(
          url: urlController.text,
          label: labelController.text,
          autoUpdate: autoUpdate,
          autoUpdateDuration: Duration(
            minutes: int.parse(
              autoUpdateDurationController.text,
            ),
          ),
        );
    final hasUpdate = widget.profile.url != profile.url;
    if (fileData != null) {
      if (profile.type == ProfileType.url && autoUpdate) {
        final res = await globalState.showMessage(
          title: appLocalizations.tip,
          message: TextSpan(
            text: appLocalizations.profileHasUpdate,
          ),
        );
        if (res == true) {
          profile = profile.copyWith(
            autoUpdate: false,
          );
        }
      }
      appController.setProfileAndAutoApply(await profile.saveFile(fileData!));
    } else if (!hasUpdate) {
      appController.setProfileAndAutoApply(profile);
    } else {
      globalState.homeScaffoldKey.currentState?.loadingRun(
        () async {
          await Future.delayed(
            commonDuration,
          );
          if (hasUpdate) {
            await appController.refreshProfile(profile);
          }
        },
      );
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _setAutoUpdate(bool value) {
    if (autoUpdate == value) return;
    setState(() {
      autoUpdate = value;
    });
  }

  Future<FileInfo?> _getFileInfo(path) async {
    final file = File(path);
    if (!await file.exists()) {
      return null;
    }
    final lastModified = await file.lastModified();
    final size = await file.length();
    return FileInfo(
      size: size,
      lastModified: lastModified,
    );
  }

  Future<void> _handleSaveEdit(BuildContext context, String data) async {
    final message = await globalState.safeRun<String>(
      () async {
        final message = await clashCore.validateConfig(data);
        return message;
      },
      silence: false,
    );
    if (message?.isNotEmpty == true) {
      globalState.showMessage(
        title: appLocalizations.tip,
        message: TextSpan(text: message),
      );
      return;
    }
    if (context.mounted) {
      Navigator.of(context).pop(data);
    }
  }

  Future<void> _editProfileFile() async {
    if (rawText == null) {
      final profilePath = await appPath.getProfilePath(widget.profile.id);
      final file = File(profilePath);
      if (await file.exists()) {
        rawText = await file.readAsString();
      }
    }
    if (!mounted) return;
    final title = widget.profile.label ?? widget.profile.id;

    // macOS lives in the tray popover — too cramped to edit a config. Open it in
    // a standalone native window (its own engine, see editor_window). Its Save
    // round-trips here to validate + persist via the core, then closes.
    if (Platform.isMacOS) {
      await EditorWindowBridge.open(
        title: title,
        content: rawText!,
        isDark: Theme.of(context).brightness == Brightness.dark,
        saveLabel: appLocalizations.save,
        // A URL profile with auto-update on would overwrite manual edits on its
        // next refresh — the window asks whether to disable auto-update, exactly
        // like _handleConfirm does for the in-app editor.
        promptAutoUpdate: widget.profile.type == ProfileType.url && autoUpdate,
        promptTitle: appLocalizations.tip,
        promptMessage: appLocalizations.profileHasUpdate,
        confirmLabel: appLocalizations.confirm,
        cancelLabel: appLocalizations.cancel,
        onSave: (content, disableAutoUpdate) async {
          try {
            var saved = await widget.profile.saveFileWithString(content);
            if (disableAutoUpdate) {
              saved = saved.copyWith(autoUpdate: false);
            }
            globalState.appController.setProfileAndAutoApply(saved);
            if (mounted) {
              setState(() {
                rawText = content;
                fileData = null;
                if (disableAutoUpdate) {
                  autoUpdate = false;
                }
              });
              fileInfoNotifier.value = fileInfoNotifier.value?.copyWith(
                size: utf8.encode(content).length,
                lastModified: DateTime.now(),
              );
            }
            return null;
          } catch (e) {
            return e.toString();
          }
        },
      );
      return;
    }

    final editorPage = EditorPage(
      title: title,
      content: rawText!,
      onSave: (context, _, content) {
        _handleSaveEdit(context, content);
      },
      onPop: (context, _, content) async {
        if (content == rawText) {
          return true;
        }
        final res = await globalState.showMessage(
          title: title,
          cancelText: appLocalizations.discardChanges,
          confirmText: appLocalizations.save,
          message: TextSpan(
            text: appLocalizations.hasCacheChange,
          ),
        );
        if (res == true && context.mounted) {
          await _handleSaveEdit(context, content);
        }
        return res == false;
      },
    );
    final data = await BaseNavigator.modal<String>(
      globalState.homeScaffoldKey.currentContext!,
      editorPage,
    );
    if (!mounted || data == null) {
      return;
    }
    setState(() {
      rawText = data;
      fileData = Uint8List.fromList(utf8.encode(data));
    });
    fileInfoNotifier.value = fileInfoNotifier.value?.copyWith(
      size: fileData?.length ?? 0,
      lastModified: DateTime.now(),
    );
  }

  Future<bool> _handleBack() async {
    final res = await globalState.showMessage(
      title: appLocalizations.tip,
      message: TextSpan(text: appLocalizations.fileIsUpdate),
      cancelText: appLocalizations.discardChanges,
      confirmText: appLocalizations.save,
    );
    if (res == true && mounted) await _handleConfirm();
    return res == false;
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      ListItem(
        title: TextFormField(
          focusNode: _labelFocus,
          textInputAction: TextInputAction.next,
          controller: labelController,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: appLocalizations.name,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return appLocalizations.profileNameNullValidationDesc;
            }
            return null;
          },
        ),
      ),
      if (widget.profile.type == ProfileType.url) ...[
        ListItem(
          title: TextFormField(
            focusNode: _urlFocus,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.url,
            controller: urlController,
            maxLines: 5,
            minLines: 1,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: appLocalizations.url,
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return appLocalizations.profileUrlNullValidationDesc;
              }
              if (!value.isUrl) {
                return appLocalizations.profileUrlInvalidValidationDesc;
              }
              return null;
            },
          ),
        ),
        ListItem.switchItem(
          title: Text(appLocalizations.autoUpdate),
          delegate: SwitchDelegate<bool>(
            value: autoUpdate,
            onChanged: _setAutoUpdate,
          ),
        ),
        if (autoUpdate)
          ListItem(
            title: TextFormField(
              focusNode: _intervalFocus,
              textInputAction: TextInputAction.next,
              controller: autoUpdateDurationController,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: appLocalizations.autoUpdateInterval,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return appLocalizations
                      .profileAutoUpdateIntervalNullValidationDesc;
                }
                try {
                  int.parse(value);
                } catch (_) {
                  return appLocalizations
                      .profileAutoUpdateIntervalInvalidValidationDesc;
                }
                return null;
              },
            ),
          ),
      ],
      ValueListenableBuilder<FileInfo?>(
        valueListenable: fileInfoNotifier,
        builder: (_, fileInfo, __) => FadeThroughBox(
          child: fileInfo == null
              ? Container()
              : ListItem(
                  title: Text(
                    appLocalizations.profile,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        height: 4,
                      ),
                      Text(
                        fileInfo.desc,
                      ),
                      const SizedBox(
                        height: 8,
                      ),
                      Wrap(
                        runSpacing: 6,
                        spacing: 12,
                        children: [
                          TVFocusEffect(
                            enabled: _isAndroidTV,
                            borderRadius: BorderRadius.circular(8),
                            child: CommonChip(
                              avatar: const Icon(Icons.edit),
                              label: appLocalizations.edit,
                              onPressed: _editProfileFile,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ),
    ];
    return CommonPopScope(
      canPop: fileData == null,
      onPop: _handleBack,
      child: FloatLayout(
        floatingWidget: FloatWrapper(
          child: TVFocusEffect(
            enabled: _isAndroidTV,
            borderRadius: BorderRadius.circular(16),
            child: FloatingActionButton.extended(
              heroTag: null,
              onPressed: _handleConfirm,
              label: Text(appLocalizations.save),
              icon: const Icon(Icons.save),
            ),
          ),
        ),
        child: Form(
          key: _formKey,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 16,
            ),
            child: ListView.separated(
              padding: kMaterialListPadding.copyWith(
                bottom: 72,
              ),
              itemBuilder: (_, index) => items[index],
              separatorBuilder: (_, __) => const SizedBox(
                height: 24,
              ),
              itemCount: items.length,
            ),
          ),
        ),
      ),
    );
  }
}
