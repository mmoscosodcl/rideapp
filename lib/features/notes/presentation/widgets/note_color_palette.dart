import 'package:flutter/material.dart';

/// Material 3 friendly note tint swatches indexed by `NoteEntity.colorIndex`.
class NoteColorPalette {
  const NoteColorPalette._();

  static const List<Color> lightTints = <Color>[
    Color(0xFFFFFFFF), // 0: Default
    Color(0xFFFFF8E1), // 1: Warm Amber
    Color(0xFFE8F5E9), // 2: Sage Green
    Color(0xFFE3F2FD), // 3: Sky Blue
    Color(0xFFF3E5F5), // 4: Soft Lavender
    Color(0xFFFCE4EC), // 5: Rose Blush
    Color(0xFFE0F2F1), // 6: Mint Teal
  ];

  static const List<Color> darkTints = <Color>[
    Color(0xFF1F222D),
    Color(0xFF332B1A),
    Color(0xFF1C2E22),
    Color(0xFF1A2838),
    Color(0xFF2B2034),
    Color(0xFF361F28),
    Color(0xFF192E2C),
  ];

  static Color resolve(BuildContext context, int colorIndex) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? darkTints : lightTints;
    if (colorIndex < 0 || colorIndex >= palette.length) {
      return palette.first;
    }
    return palette[colorIndex];
  }
}
