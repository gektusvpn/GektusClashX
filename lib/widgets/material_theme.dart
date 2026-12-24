import 'package:flutter/material.dart';

import 'progress_theme.dart';

// Flutter's adaptiveClickable uses the arrow on native desktops. Resolve by
// enabled state instead, including when an action becomes busy under the mouse.
const _cursor = WidgetStateMouseCursor.clickable;
const _actionStyle = ButtonStyle(mouseCursor: _cursor);

ThemeData appMaterialTheme({
  ColorScheme? colorScheme,
  Brightness? brightness,
  BottomSheetThemeData? bottomSheetTheme,
  PageTransitionsTheme? pageTransitionsTheme,
  String? fontFamily,
}) =>
    ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: brightness,
      fontFamily: fontFamily,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      progressIndicatorTheme: materialProgressTheme,
      bottomSheetTheme: bottomSheetTheme,
      pageTransitionsTheme: pageTransitionsTheme,
      iconButtonTheme: const IconButtonThemeData(style: _actionStyle),
      filledButtonTheme: const FilledButtonThemeData(style: _actionStyle),
      outlinedButtonTheme: const OutlinedButtonThemeData(style: _actionStyle),
      textButtonTheme: const TextButtonThemeData(style: _actionStyle),
      menuButtonTheme: const MenuButtonThemeData(style: _actionStyle),
      floatingActionButtonTheme:
          const FloatingActionButtonThemeData(mouseCursor: _cursor),
      checkboxTheme: const CheckboxThemeData(mouseCursor: _cursor),
      radioTheme: const RadioThemeData(mouseCursor: _cursor),
      switchTheme: const SwitchThemeData(mouseCursor: _cursor),
    );
