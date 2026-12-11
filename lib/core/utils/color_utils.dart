import 'package:flutter/material.dart';

/// Parses `#RRGGBB` / `RRGGBB` / `#AARRGGBB` strings into a [Color].
/// Returns `null` if the value is empty or invalid.
Color? parseHexColor(String? hex) {
  if (hex == null) return null;
  var value = hex.trim().replaceFirst('#', '');
  if (value.length == 6) value = 'FF$value';
  if (value.length != 8) return null;
  final parsed = int.tryParse(value, radix: 16);
  return parsed == null ? null : Color(parsed);
}
