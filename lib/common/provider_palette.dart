import 'package:flutter/material.dart';
import 'package:gektusclashx/models/config.dart';

/// The subscription controls only palette properties, never brightness or type.
ThemeProps? providerPalette(ThemeProps personal, String? header) {
  if (header == null || header.trim().isEmpty) return null;
  int? seed;
  DynamicSchemeVariant? variant;
  var pureBlack = false;
  for (final part in header.toLowerCase().split(':')) {
    final token = part.trim();
    if (token == 'pureblack') {
      pureBlack = true;
    } else if (RegExp(r'^#?(?:[0-9a-f]{6}|[0-9a-f]{8})$').hasMatch(token)) {
      final hex = token.replaceFirst('#', '');
      seed = int.parse(hex.length == 6 ? 'ff$hex' : hex, radix: 16);
    } else {
      for (final candidate in DynamicSchemeVariant.values) {
        if (token == candidate.name.toLowerCase()) variant = candidate;
      }
    }
  }
  if (seed == null && variant == null && !pureBlack) return null;
  return _palette(personal, seed, variant, pureBlack);
}

ThemeProps? structuredPalette(ThemeProps personal, Map<String, String> fields) {
  final color = fields['color'] ?? '';
  final seed = RegExp(r'^#[a-f0-9]{6}$').hasMatch(color)
      ? 0xff000000 | int.parse(color.substring(1), radix: 16)
      : null;
  final variant = DynamicSchemeVariant.values
      .where((v) => v.name.toLowerCase() == fields['variant'])
      .firstOrNull;
  final pureBlack = bool.tryParse(fields['pure-black'] ?? '');
  if (seed == null && variant == null && pureBlack == null) return null;
  return _palette(personal, seed, variant, pureBlack ?? personal.pureBlack);
}

ThemeProps _palette(ThemeProps personal, int? seed,
        DynamicSchemeVariant? variant, bool pureBlack) =>
    personal.copyWith(
      primaryColor: seed ?? personal.primaryColor,
      primaryColors: seed == null || personal.primaryColors.contains(seed)
          ? personal.primaryColors
          : [...personal.primaryColors, seed],
      schemeVariant: variant ?? personal.schemeVariant,
      pureBlack: pureBlack,
    );
