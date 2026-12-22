import 'dart:convert';

import 'package:flutter/material.dart';

enum AppThemePreference { light, dark, system }

enum AppAccent {
  coral('Coral', Color(0xFFFF8B73), Color(0xFF1B2B2A)),
  sunny('Sunny', Color(0xFFFFCB45), Color(0xFF1B2B2A)),
  mint('Mint', Color(0xFF62D6AA), Color(0xFF1B2B2A)),
  sky('Sky', Color(0xFF82C6FF), Color(0xFF1B2B2A));

  const AppAccent(this.label, this.color, this.onColor);
  final String label;
  final Color color;
  final Color onColor;
}

class AppPreferences {
  const AppPreferences({
    this.themePreference = AppThemePreference.light,
    this.accent = AppAccent.coral,
    this.compactCards = false,
    this.autoRefreshNotices = true,
    this.showClassReminders = true,
    this.showSampleBadges = true,
    this.map3dDefault = true,
    this.defaultTab = 0,
    this.seenWelcome = false,
  });

  factory AppPreferences.decode(String? encoded) {
    const fallback = AppPreferences();
    if (encoded == null) return fallback;
    try {
      final json = jsonDecode(encoded) as Map<String, dynamic>;
      T byName<T extends Enum>(List<T> values, String key, T or) =>
          values.asNameMap()[json[key]] ?? or;
      bool flag(String key, bool or) => json[key] as bool? ?? or;
      return AppPreferences(
        themePreference: byName(
          AppThemePreference.values,
          'theme',
          fallback.themePreference,
        ),
        accent: byName(AppAccent.values, 'accent', fallback.accent),
        compactCards: flag('compactCards', fallback.compactCards),
        autoRefreshNotices: flag(
          'autoRefreshNotices',
          fallback.autoRefreshNotices,
        ),
        showClassReminders: flag(
          'showClassReminders',
          fallback.showClassReminders,
        ),
        showSampleBadges: flag('showSampleBadges', fallback.showSampleBadges),
        map3dDefault: flag('map3dDefault', fallback.map3dDefault),
        defaultTab: (json['startTab'] as int? ?? 0).clamp(0, 3),
        seenWelcome: flag('seenWelcome', false),
      );
    } catch (_) {
      return fallback;
    }
  }

  String encode() => jsonEncode(<String, Object>{
    'theme': themePreference.name,
    'accent': accent.name,
    'compactCards': compactCards,
    'autoRefreshNotices': autoRefreshNotices,
    'showClassReminders': showClassReminders,
    'showSampleBadges': showSampleBadges,
    'map3dDefault': map3dDefault,
    'startTab': defaultTab,
    'seenWelcome': seenWelcome,
  });

  final AppThemePreference themePreference;
  final AppAccent accent;
  final bool compactCards;
  final bool autoRefreshNotices;
  final bool showClassReminders;
  final bool showSampleBadges;
  final bool map3dDefault;
  final int defaultTab;
  final bool seenWelcome;

  AppPreferences copyWith({
    AppThemePreference? themePreference,
    AppAccent? accent,
    bool? compactCards,
    bool? autoRefreshNotices,
    bool? showClassReminders,
    bool? showSampleBadges,
    bool? map3dDefault,
    int? defaultTab,
    bool? seenWelcome,
  }) {
    return AppPreferences(
      themePreference: themePreference ?? this.themePreference,
      accent: accent ?? this.accent,
      compactCards: compactCards ?? this.compactCards,
      autoRefreshNotices: autoRefreshNotices ?? this.autoRefreshNotices,
      showClassReminders: showClassReminders ?? this.showClassReminders,
      showSampleBadges: showSampleBadges ?? this.showSampleBadges,
      map3dDefault: map3dDefault ?? this.map3dDefault,
      defaultTab: defaultTab ?? this.defaultTab,
      seenWelcome: seenWelcome ?? this.seenWelcome,
    );
  }
}

/// Warm neutrals, deep teal and one bright accent the student picks.
/// Installed as a theme extension; read it with [AppPalette.of].
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.ink,
    required this.hero,
    required this.heroDeep,
    required this.accent,
    required this.onAccent,
    required this.cream,
    required this.paper,
    required this.card,
    required this.lilac,
    required this.mint,
    required this.peach,
    required this.muted,
    required this.line,
    required this.good,
    required this.alert,
  });

  factory AppPalette.from(Brightness brightness, AppAccent accent) =>
      brightness == Brightness.dark
      ? AppPalette(
          isDark: true,
          ink: const Color(0xFFF4F6F4),
          hero: const Color(0xFF12695F),
          heroDeep: const Color(0xFF0C4C45),
          accent: accent.color,
          onAccent: accent.onColor,
          cream: const Color(0xFF111918),
          paper: const Color(0xFF16211F),
          card: const Color(0xFF1C2826),
          lilac: const Color(0xFF2B3937),
          mint: const Color(0xFF1D4237),
          peach: const Color(0xFF4A3029),
          muted: const Color(0xFFAEBBB8),
          line: const Color(0xFF31413E),
          good: const Color(0xFF74D9B4),
          alert: const Color(0xFFFF9C9C),
        )
      : AppPalette(
          isDark: false,
          ink: const Color(0xFF1B2B2A),
          hero: const Color(0xFF0F6A5F),
          heroDeep: const Color(0xFF0B4F48),
          accent: accent.color,
          onAccent: accent.onColor,
          cream: const Color(0xFFFCF5F3),
          paper: const Color(0xFFFFFBFA),
          card: Colors.white,
          lilac: const Color(0xFFF5E9E5),
          mint: const Color(0xFFD5F1E5),
          peach: const Color(0xFFFFE3D8),
          muted: const Color(0xFF5C6A68),
          line: const Color(0xFFEFE2DD),
          good: const Color(0xFF14795F),
          alert: const Color(0xFFB92B45),
        );

  /// Soft card fills: coral, sun, mint, sky and rose. Carry [ink] text.
  List<Color> get tints => isDark ? _darkTints : _lightTints;

  static const _lightTints = [
    Color(0xFFFFDFD5),
    Color(0xFFFFEDB8),
    Color(0xFFCDF2E1),
    Color(0xFFD3E9FF),
    Color(0xFFFDDCEA),
  ];
  static const _darkTints = [
    Color(0xFF57332A),
    Color(0xFF4A3E1C),
    Color(0xFF1C4637),
    Color(0xFF1F3E58),
    Color(0xFF522E46),
  ];

  /// The same tint every time for the same label.
  Color tintFor(String label) =>
      tints[label.codeUnits.fold(0, (sum, unit) => sum + unit) % tints.length];

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>()!;

  final bool isDark;

  /// Main text and icon colour on [card], [cream] and the tints.
  final Color ink;

  /// Hero surfaces; always carries white text.
  final Color hero;
  final Color heroDeep;

  /// Fill colour for primary actions. Too light for text on light surfaces.
  final Color accent;
  final Color onAccent;
  final Color cream;
  final Color paper;
  final Color card;
  final Color lilac;
  final Color mint;
  final Color peach;
  final Color muted;
  final Color line;
  final Color good;
  final Color alert;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) =>
      other == null || t < .5 ? this : other;
}
