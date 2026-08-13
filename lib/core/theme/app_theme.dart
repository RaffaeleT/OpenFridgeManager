import 'package:flutter/material.dart';

import 'semantic_colors.dart';

/// Builds the Material 3 [ThemeData] for the app, in both light and dark
/// variants, each carrying a registered [SemanticColors] extension.
abstract final class AppTheme {
  static const _seedColor = Color(0xFF2E7D32);

  /// The light theme.
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
    ),
    extensions: const [SemanticColors.light],
  );

  /// The dark theme.
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
    ),
    extensions: const [SemanticColors.dark],
  );
}
