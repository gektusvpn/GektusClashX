import 'package:gektusclashx/manager/message_manager.dart';
import 'package:gektusclashx/widgets/scaffold.dart';
import 'package:flutter/material.dart';

extension BuildContextExtension on BuildContext {
  CommonScaffoldState? get commonScaffoldState =>
      findAncestorStateOfType<CommonScaffoldState>();

  Future<void>? showNotifier(String text, {String? id}) =>
      findAncestorStateOfType<MessageManagerState>()?.message(text, id: id);

  void dismissNotifier(String id) =>
      findAncestorStateOfType<MessageManagerState>()?.dismiss(id);

  void showSnackBar(
    String message, {
    SnackBarAction? action,
  }) {
    final compact = viewWidth < 600;
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        action: action,
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1500),
        width: compact ? null : 420,
        margin: compact ? const EdgeInsets.fromLTRB(16, 0, 16, 16) : null,
      ),
    );
  }

  Size get appSize => MediaQuery.of(this).size;

  double get viewWidth => appSize.width;

  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  TextTheme get textTheme => Theme.of(this).textTheme;

  T? findLastStateOfType<T extends State>() {
    T? state;

    void visitor(Element element) {
      if (!element.mounted) {
        return;
      }
      if (element is StatefulElement) {
        if (element.state is T) {
          state = element.state as T;
        }
      }
      element.visitChildren(visitor);
    }

    visitor(this as Element);
    return state;
  }
}
