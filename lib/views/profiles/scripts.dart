import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/pages/editor.dart';
import 'package:gektusclashx/providers/config.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/card.dart';
import 'package:gektusclashx/widgets/input.dart';
import 'package:gektusclashx/widgets/list.dart';
import 'package:gektusclashx/widgets/null_status.dart';
import 'package:gektusclashx/widgets/popup.dart';
import 'package:gektusclashx/widgets/scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ScriptsView extends ConsumerStatefulWidget {
  const ScriptsView({super.key});

  @override
  ConsumerState<ScriptsView> createState() => _ScriptsViewState();
}

class _ScriptsViewState extends ConsumerState<ScriptsView> {
  Future<void> _handleDelScript(String label) async {
    final res = await globalState.showMessage(
      message:
          TextSpan(text: appLocalizations.deleteTip(appLocalizations.script)),
    );
    if (res != true) {
      return;
    }
    ref.read(scriptStateProvider.notifier).del(label);
  }

  Widget _buildContent() => Consumer(builder: (_, ref, __) {
        final vm2 = ref.watch(scriptStateProvider.select(
          (state) => VM2(a: state.currentId, b: state.scripts),
        ));
        final currentId = vm2.a;
        final scripts = vm2.b;
        if (scripts.isEmpty) {
          return NullStatus(
            label: appLocalizations.nullScriptTip,
          );
        }
        return ListView.builder(
          padding: kMaterialListPadding.copyWith(
            bottom: 16 + 64,
          ),
          itemCount: scripts.length,
          itemBuilder: (_, index) {
            final script = scripts[index];
            return Container(
              padding: kTabLabelPadding,
              margin: const EdgeInsets.symmetric(
                vertical: 6,
              ),
              child: CommonCard(
                type: CommonCardType.filled,
                radius: 16,
                child: ListItem.radio(
                  padding: const EdgeInsets.only(
                    left: 12,
                    right: 12,
                  ),
                  title: Text(script.label),
                  delegate: RadioDelegate(
                    value: script.id,
                    groupValue: currentId,
                    onChanged: (_) {
                      ref.read(scriptStateProvider.notifier).setId(
                            script.id,
                          );
                    },
                  ),
                  trailing: CommonPopupBox(
                    targetBuilder: (open, focusNode, statesController) =>
                        IconButton(
                      focusNode: focusNode,
                      statesController: statesController,
                      onPressed: () {
                        open();
                      },
                      icon: const Icon(
                        Icons.more_vert,
                      ),
                    ),
                    popup: CommonPopupMenu(
                      items: [
                        PopupMenuItemData(
                          icon: Icons.edit,
                          label: appLocalizations.edit,
                          onPressed: () {
                            _handleToEditor(
                              script: script,
                            );
                          },
                        ),
                        PopupMenuItemData(
                          icon: Icons.delete,
                          label: appLocalizations.delete,
                          onPressed: () {
                            _handleDelScript(
                              script.label,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      });

  Future<void> _handleEditorSave(_, String title, String content,
      {Script? script}) async {
    var newScript = script?.copyWith(
          label: title,
          content: content,
        ) ??
        Script.create(
          label: title,
          content: content,
        );
    if (newScript.label.isEmpty) {
      final res = await globalState.showCommonDialog<String>(
        child: InputDialog(
          title: appLocalizations.save,
          value: "",
          hintText: appLocalizations.pleaseEnterScriptName,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return appLocalizations.emptyTip(appLocalizations.name);
            }
            if (value != script?.label) {
              final isExits =
                  ref.read(scriptStateProvider.notifier).isExits(value);
              if (isExits) {
                return appLocalizations.existsTip(
                  appLocalizations.name,
                );
              }
            }
            return null;
          },
        ),
      );
      if (res == null || res.isEmpty) {
        return;
      }
      newScript = newScript.copyWith(label: res);
    }
    if (newScript.label != script?.label) {
      final isExits =
          ref.read(scriptStateProvider.notifier).isExits(newScript.label);
      if (isExits) {
        globalState.showMessage(
          message: TextSpan(
            text: appLocalizations.existsTip(appLocalizations.name),
          ),
        );
        return;
      }
    }
    ref.read(scriptStateProvider.notifier).setScript(newScript);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<bool> _handleEditorPop(
    _,
    String title,
    String content,
    String raw, {
    Script? script,
  }) async {
    if (content == raw && title == (script?.label ?? '')) {
      return true;
    }
    final res = await globalState.showMessage(
      message: TextSpan(text: appLocalizations.saveChanges),
      cancelText: appLocalizations.discardChanges,
      confirmText: appLocalizations.save,
    );
    if (res == true && mounted) {
      await _handleEditorSave(context, title, content, script: script);
    }
    return res == false;
  }

  void _handleToEditor({Script? script}) {
    final title = script?.label ?? "";
    final raw = script?.content ?? scriptTemplate;
    BaseNavigator.modal(
      context,
      EditorPage(
        titleEditable: true,
        title: title,
        supportRemoteDownload: true,
        onSave: (context, title, content) {
          _handleEditorSave(
            context,
            title,
            content,
            script: script,
          );
        },
        onPop: (context, title, content) => _handleEditorPop(
          context,
          title,
          content,
          raw,
          script: script,
        ),
        languages: const [
          Language.javaScript,
        ],
        content: raw,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => CommonScaffold(
        disableBackground: true,
        floatingActionButton: FloatingActionButton(
          onPressed: _handleToEditor,
          child: const Icon(Icons.add),
        ),
        body: _buildContent(),
        title: appLocalizations.script,
      );
}
