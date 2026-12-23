import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/models/common.dart';
import 'package:gektusclashx/providers/providers.dart' show isAndroidTVProvider;
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/dialog.dart';
import 'package:gektusclashx/widgets/null_status.dart';

import 'effect.dart';
import 'float_layout.dart';
import 'list.dart';
import 'settings_group.dart';

class OptionsDialog<T> extends ConsumerWidget {
  const OptionsDialog({
    super.key,
    required this.title,
    required this.options,
    required this.textBuilder,
    this.subtitleBuilder,
    this.trailingBuilder,
    required this.value,
  });
  final String title;
  final List<T> options;
  final T value;
  final String Function(T value) textBuilder;
  final Widget? Function(T value)? subtitleBuilder;
  final Widget Function(T value)? trailingBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(16),
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 400),
      title: Text(title,
          style: MediaQuery.textScalerOf(context).scale(16) > 20
              ? theme.textTheme.titleMedium
              : null),
      contentPadding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      // RadioGroup maps arrow keys to selection. On a remote the same arrows
      // only move focus. The choice is committed by the centre button.
      content: isTV
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final (index, option) in options.indexed)
                  TVFocusEffect(
                    enabled: true,
                    scrollAlignment: 0.5,
                    borderRadius: BorderRadius.circular(16),
                    child: Material(
                      color: option == value
                          ? colors.secondaryContainer
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        autofocus: option == value ||
                            (index == 0 && !options.contains(value)),
                        selected: option == value,
                        selectedColor: colors.onSecondaryContainer,
                        title: Text(textBuilder(option)),
                        subtitle: subtitleBuilder?.call(option),
                        leading: trailingBuilder?.call(option),
                        trailing: option == value
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onTap: () => Navigator.of(context).pop(option),
                      ),
                    ),
                  ),
              ],
            )
          : RadioGroup<T>(
              groupValue: value,
              onChanged: (option) => Navigator.of(context).pop(option),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  for (final option in options)
                    Material(
                      color: option == value
                          ? colors.secondaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: RadioListTile<T>(
                        value: option,
                        autofocus: option == value,
                        selected: option == value,
                        activeColor: colors.onSecondaryContainer,
                        title: Text(textBuilder(option)),
                        subtitle: subtitleBuilder?.call(option),
                        secondary: trailingBuilder?.call(option),
                        contentPadding:
                            const EdgeInsetsDirectional.only(start: 4, end: 12),
                        horizontalTitleGap: 4,
                        minTileHeight: 48,
                        minVerticalPadding: 10,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class CommonCheckBox extends StatelessWidget {
  const CommonCheckBox({
    required this.value,
    required this.onChanged,
    this.isCircle = false,
    super.key,
  });
  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final bool isCircle;

  @override
  Widget build(BuildContext context) => Checkbox(
        shape: isCircle ? const CircleBorder() : null,
        value: value,
        onChanged: onChanged,
      );
}

class InputDialog extends StatefulWidget {
  const InputDialog({
    super.key,
    required this.title,
    required this.value,
    this.suffixText,
    this.resetValue,
    this.hintText,
    this.validator,
    this.labelText,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
  });
  final String title;
  final String value;
  final String? suffixText;
  final String? labelText;
  final String? resetValue;
  final String? hintText;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;

  @override
  State<InputDialog> createState() => _InputDialogState();
}

class _InputDialogState extends State<InputDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController textController;

  String get value => widget.value;

  String get title => widget.title;

  String? get suffixText => widget.suffixText;

  @override
  void initState() {
    super.initState();
    textController = TextEditingController(
      text: value,
    );
  }

  Future<void> _handleUpdate() async {
    if (_formKey.currentState?.validate() == false) return;
    final text = textController.value.text;
    Navigator.of(context).pop<String>(text);
  }

  Future<void> _handleReset() async {
    if (widget.resetValue == null) {
      return;
    }
    Navigator.of(context).pop<String>(widget.resetValue);
  }

  @override
  Widget build(BuildContext context) => CommonDialog(
        title: title,
        actions: [
          if (widget.resetValue != null &&
              textController.value.text != widget.resetValue) ...[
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
        child: Form(
          autovalidateMode: widget.autovalidateMode,
          key: _formKey,
          child: Wrap(
            runSpacing: 16,
            children: [
              TextFormField(
                keyboardType: TextInputType.url,
                maxLines: 5,
                minLines: 1,
                controller: textController,
                onFieldSubmitted: (_) {
                  _handleUpdate();
                },
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  suffixText: suffixText,
                  hintText: widget.hintText,
                  labelText: widget.labelText,
                ),
                validator: widget.validator,
              ),
            ],
          ),
        ),
      );
}

class ListInputPage extends StatelessWidget {
  const ListInputPage({
    super.key,
    required this.title,
    required this.items,
    required this.titleBuilder,
    required this.onChange,
    this.leadingBuilder,
    this.valueLabel,
    this.subtitleBuilder,
  });
  final String title;
  final List<String> items;
  final Widget Function(String item) titleBuilder;
  final Widget Function(String item)? subtitleBuilder;
  final Widget Function(String item)? leadingBuilder;
  final String? valueLabel;
  final Function(List<String> items) onChange;

  Future<void> _handleAddOrEdit([String? item]) async {
    String? uniqueValidator(String? value) {
      final index = items.indexWhere(
        (entry) => entry == value,
      );
      final current = item == value;
      if (index != -1 && !current) {
        return appLocalizations.existsTip(appLocalizations.value);
      }
      return null;
    }

    final valueField = Field(
      label: valueLabel ?? appLocalizations.value,
      value: item ?? "",
      validator: uniqueValidator,
    );
    final value = await globalState.showCommonDialog<String>(
      child: AddDialog(
        valueField: valueField,
        title: title,
      ),
    );
    if (value == null) return;
    final index = items.indexWhere(
      (entry) => entry == item,
    );
    final nextItems = List<String>.from(items);
    if (item != null) {
      nextItems[index] = value;
    } else {
      nextItems.add(value);
    }
    onChange(nextItems);
  }

  void _handleDelete(String? item) {
    final entries = List<String>.from(
      items,
    );
    final index = entries.indexWhere(
      (entry) => entry == item,
    );
    if (index != -1) {
      entries.removeAt(index);
    }
    onChange(entries);
  }

  @override
  Widget build(BuildContext context) => FloatLayout(
        floatingWidget: FloatWrapper(
          child: FloatingActionButton(
            tooltip: appLocalizations.add,
            onPressed: () => _handleAddOrEdit(),
            child: const Icon(Icons.add),
          ),
        ),
        child: items.isEmpty
            ? NullStatus(label: appLocalizations.noData)
            : ReorderableListView.builder(
                padding: const EdgeInsets.only(
                  top: 16,
                  bottom: 16 + 64,
                ),
                buildDefaultDragHandles: false,
                proxyDecorator: proxyDecorator,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final e = items[index];
                  return _InputItem(
                    key: ValueKey(e),
                    ReorderableDelayedDragStartListener(
                      index: index,
                      child: ListItem(
                        onTap: () => _handleAddOrEdit(e),
                        leading: leadingBuilder?.call(e),
                        title: titleBuilder(e),
                        subtitle: subtitleBuilder?.call(e),
                        trailing: IconButton(
                          tooltip: appLocalizations.delete,
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () {
                            _handleDelete(e);
                          },
                        ),
                      ),
                    ),
                    radius: settingsRowRadius(index, items.length),
                  );
                },
                onReorder: (oldIndex, newIndex) {
                  if (oldIndex < newIndex) {
                    newIndex -= 1;
                  }
                  final nextItems = List<String>.from(items);
                  final item = nextItems.removeAt(oldIndex);
                  nextItems.insert(newIndex, item);
                  onChange(nextItems);
                },
              ),
      );
}

class MapInputPage extends StatelessWidget {
  const MapInputPage({
    super.key,
    required this.title,
    required this.map,
    required this.titleBuilder,
    required this.onChange,
    this.leadingBuilder,
    this.keyLabel,
    this.valueLabel,
    this.subtitleBuilder,
  });
  final String title;
  final Map<String, String> map;
  final Widget Function(MapEntry<String, String> item) titleBuilder;
  final Widget Function(MapEntry<String, String> item)? subtitleBuilder;
  final Widget Function(MapEntry<String, String> item)? leadingBuilder;
  final String? keyLabel;
  final String? valueLabel;
  final Function(Map<String, String> items) onChange;

  List<MapEntry<String, String>> get items =>
      List<MapEntry<String, String>>.from(
        map.entries,
      );

  Future<void> _handleAddOrEdit([MapEntry<String, String>? item]) async {
    String? uniqueValidator(String? value) {
      final index = items.indexWhere(
        (entry) => entry.key == value,
      );
      final current = item?.key == value;
      if (index != -1 && !current) {
        return appLocalizations.existsTip(appLocalizations.key);
      }
      return null;
    }

    final keyField = Field(
      label: keyLabel ?? appLocalizations.key,
      value: item == null ? "" : item.key,
      validator: uniqueValidator,
    );

    final valueField = Field(
      label: valueLabel ?? appLocalizations.value,
      value: item == null ? "" : item.value,
    );

    final value = await globalState.showCommonDialog<MapEntry<String, String>>(
      child: AddDialog(
        keyField: keyField,
        valueField: valueField,
        title: title,
      ),
    );
    if (value == null) return;
    final index = items.indexWhere(
      (entry) => entry.key == item?.key,
    );

    final nextItems = List<MapEntry<String, String>>.from(items);
    if (item != null) {
      nextItems[index] = value;
    } else {
      nextItems.add(value);
    }
    onChange(Map.fromEntries(nextItems));
  }

  void _handleDelete(MapEntry<String, String> item) {
    final entries = List<MapEntry<String, String>>.from(
      items,
    );
    final index = entries.indexWhere(
      (entry) => entry.key == item.key && item.value == entry.value,
    );
    if (index != -1) {
      entries.removeAt(index);
    }
    onChange(Map.fromEntries(entries));
  }

  @override
  Widget build(BuildContext context) => FloatLayout(
        floatingWidget: FloatWrapper(
          child: FloatingActionButton(
            tooltip: appLocalizations.add,
            onPressed: () => _handleAddOrEdit(),
            child: const Icon(Icons.add),
          ),
        ),
        child: items.isEmpty
            ? NullStatus(label: appLocalizations.noData)
            : ReorderableListView.builder(
                padding: const EdgeInsets.only(
                  top: 16,
                  bottom: 16 + 64,
                ),
                proxyDecorator: proxyDecorator,
                buildDefaultDragHandles: false,
                itemCount: items.length,
                itemBuilder: (_, index) {
                  final e = items[index];
                  return _InputItem(
                    key: ValueKey(e.key),
                    ReorderableDelayedDragStartListener(
                      index: index,
                      child: ListItem(
                        onTap: () => _handleAddOrEdit(e),
                        leading: leadingBuilder?.call(e),
                        title: titleBuilder(e),
                        subtitle: subtitleBuilder?.call(e),
                        trailing: IconButton(
                          tooltip: appLocalizations.delete,
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () {
                            _handleDelete(e);
                          },
                        ),
                      ),
                    ),
                    radius: settingsRowRadius(index, items.length),
                  );
                },
                onReorder: (oldIndex, newIndex) {
                  if (oldIndex < newIndex) {
                    newIndex -= 1;
                  }
                  final nextItems = List<MapEntry<String, String>>.from(items);
                  final item = nextItems.removeAt(oldIndex);
                  nextItems.insert(newIndex, item);
                  onChange(Map.fromEntries(nextItems));
                },
              ),
      );
}

class AddDialog extends StatefulWidget {
  const AddDialog({
    super.key,
    required this.title,
    this.keyField,
    required this.valueField,
  });
  final String title;
  final Field? keyField;
  final Field valueField;

  @override
  State<AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<AddDialog> {
  TextEditingController? keyController;
  late TextEditingController valueController;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  Field? get keyField => widget.keyField;

  Field get valueField => widget.valueField;

  @override
  void initState() {
    super.initState();
    if (keyField != null) {
      keyController = TextEditingController(
        text: keyField!.value,
      );
    }
    valueController = TextEditingController(
      text: valueField.value,
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (keyField != null) {
      Navigator.of(context).pop<MapEntry<String, String>>(
        MapEntry(
          keyController!.text,
          valueController.text,
        ),
      );
    } else {
      Navigator.of(context).pop<String>(
        valueController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) => CommonDialog(
        title: widget.title,
        actions: [
          TextButton(
            onPressed: _submit,
            child: Text(appLocalizations.confirm),
          )
        ],
        child: Form(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          key: _formKey,
          child: Wrap(
            runSpacing: 16,
            children: [
              if (keyField != null)
                TextFormField(
                  maxLines: 2,
                  minLines: 1,
                  controller: keyController,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: keyField!.label,
                  ),
                  validator: (value) {
                    String? res;
                    if (keyField!.validator != null) {
                      res = keyField!.validator!(value);
                    }
                    if (res != null) {
                      return res;
                    }
                    if (value == null || value.isEmpty) {
                      return appLocalizations.emptyTip(appLocalizations.key);
                    }
                    return null;
                  },
                ),
              TextFormField(
                maxLines: 3,
                minLines: 1,
                controller: valueController,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: valueField.label,
                ),
                validator: (value) {
                  String? res;
                  if (valueField.validator != null) {
                    res = valueField.validator!(value);
                  }
                  if (res != null) {
                    return res;
                  }
                  if (value == null || value.isEmpty) {
                    return appLocalizations.emptyTip(appLocalizations.value);
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      );
}

class _InputItem extends StatelessWidget {
  const _InputItem(this.child, {super.key, required this.radius});
  final Widget child;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
        child: Material(
          color: context.colorScheme.surfaceContainerHigh,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      );
}
