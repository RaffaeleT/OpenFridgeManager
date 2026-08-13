import 'package:flutter/material.dart';

/// Semantic colors used across the app for product status and storage
/// location indicators (e.g. the colored dots in master/detail lists).
///
/// Registered as a [ThemeExtension] on both the light and dark [ThemeData]
/// so widgets can look it up via `Theme.of(context).extension<SemanticColors>()`.
@immutable
class SemanticColors extends ThemeExtension<SemanticColors> {
  const SemanticColors({
    required this.statusFresh,
    required this.statusExpiring,
    required this.statusExpired,
    required this.locationFridge,
    required this.locationFreezer,
    required this.locationPantry,
    required this.locationCellar,
  });

  /// Status color: just added, well within date.
  final Color statusFresh;

  /// Status color: approaching its expiration date.
  final Color statusExpiring;

  /// Status color: past its expiration date.
  final Color statusExpired;

  /// Location color: fridge.
  final Color locationFridge;

  /// Location color: freezer.
  final Color locationFreezer;

  /// Location color: pantry.
  final Color locationPantry;

  /// Location color: cellar.
  final Color locationCellar;

  /// The light-theme instance of [SemanticColors].
  static const light = SemanticColors(
    statusFresh: Color(0xFF2E7D32),
    statusExpiring: Color(0xFFF9A825),
    statusExpired: Color(0xFFC62828),
    locationFridge: Color(0xFF90CAF9),
    locationFreezer: Color(0xFF0D47A1),
    locationPantry: Color(0xFFD7B899),
    locationCellar: Color(0xFF5D4037),
  );

  /// The dark-theme instance of [SemanticColors].
  static const dark = SemanticColors(
    statusFresh: Color(0xFF66BB6A),
    statusExpiring: Color(0xFFFFCA28),
    statusExpired: Color(0xFFEF5350),
    locationFridge: Color(0xFF64B5F6),
    locationFreezer: Color(0xFF1565C0),
    locationPantry: Color(0xFFC8A27A),
    locationCellar: Color(0xFF8D6E63),
  );

  @override
  SemanticColors copyWith({
    Color? statusFresh,
    Color? statusExpiring,
    Color? statusExpired,
    Color? locationFridge,
    Color? locationFreezer,
    Color? locationPantry,
    Color? locationCellar,
  }) {
    return SemanticColors(
      statusFresh: statusFresh ?? this.statusFresh,
      statusExpiring: statusExpiring ?? this.statusExpiring,
      statusExpired: statusExpired ?? this.statusExpired,
      locationFridge: locationFridge ?? this.locationFridge,
      locationFreezer: locationFreezer ?? this.locationFreezer,
      locationPantry: locationPantry ?? this.locationPantry,
      locationCellar: locationCellar ?? this.locationCellar,
    );
  }

  @override
  SemanticColors lerp(ThemeExtension<SemanticColors>? other, double t) {
    if (other is! SemanticColors) {
      return this;
    }
    return SemanticColors(
      statusFresh: Color.lerp(statusFresh, other.statusFresh, t)!,
      statusExpiring: Color.lerp(statusExpiring, other.statusExpiring, t)!,
      statusExpired: Color.lerp(statusExpired, other.statusExpired, t)!,
      locationFridge: Color.lerp(locationFridge, other.locationFridge, t)!,
      locationFreezer: Color.lerp(locationFreezer, other.locationFreezer, t)!,
      locationPantry: Color.lerp(locationPantry, other.locationPantry, t)!,
      locationCellar: Color.lerp(locationCellar, other.locationCellar, t)!,
    );
  }
}
