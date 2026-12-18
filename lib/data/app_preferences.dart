import 'package:flutter/material.dart';

enum AppThemePreference { light, dark, system }

enum AppAccent {
  citron('Citron', Color(0xFFC4E66B), Color(0xFF183D35)),
  amber('Amber', Color(0xFFE8A83B), Color(0xFF183D35)),
  sage('Sage', Color(0xFF7FC8A9), Color(0xFF123029)),
  terracotta('Coral', Color(0xFFE88D67), Color(0xFF1F2B28));

  const AppAccent(this.label, this.color, this.onColor);
  final String label;
  final Color color;
  final Color onColor;
}

class AppPreferences {
  const AppPreferences({
    this.themePreference = AppThemePreference.light,
    this.accent = AppAccent.citron,
    this.compactCards = false,
    this.autoRefreshNotices = true,
    this.showClassReminders = true,
    this.showSampleBadges = true,
    this.map3dDefault = true,
    this.defaultTab = 0,
  });

  final AppThemePreference themePreference;
  final AppAccent accent;
  final bool compactCards;
  final bool autoRefreshNotices;
  final bool showClassReminders;
  final bool showSampleBadges;
  final bool map3dDefault;
  final int defaultTab;

  AppPreferences copyWith({
    AppThemePreference? themePreference,
    AppAccent? accent,
    bool? compactCards,
    bool? autoRefreshNotices,
    bool? showClassReminders,
    bool? showSampleBadges,
    bool? map3dDefault,
    int? defaultTab,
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
    );
  }
}

class AppPalette {
  const AppPalette({
    required this.isDark,
    required this.ink,
    required this.plum,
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
  });

  final bool isDark;
  final Color ink;
  final Color plum;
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

  factory AppPalette.from(Brightness brightness, AppAccent accentChoice) {
    final isDark = brightness == Brightness.dark;
    if (isDark) {
      return AppPalette(
        isDark: true,
        ink: const Color(0xFFF2F0E8),
        plum: const Color(0xFF1E4B41),
        accent: accentChoice.color,
        onAccent: accentChoice.onColor,
        cream: const Color(0xFF0E1B18),
        paper: const Color(0xFF152722),
        card: const Color(0xFF192E28),
        lilac: const Color(0xFF203831),
        mint: const Color(0xFF1D332B),
        peach: const Color(0xFF332D1F),
        muted: const Color(0xFF9DB0A5),
        line: const Color(0xFF28423A),
      );
    }
    return AppPalette(
      isDark: false,
      ink: const Color(0xFF183D35),
      plum: const Color(0xFF183D35),
      accent: accentChoice.color,
      onAccent: accentChoice.onColor,
      cream: const Color(0xFFF7F5EF),
      paper: const Color(0xFFFBFAF6),
      card: Colors.white,
      lilac: const Color(0xFFE9EEE8),
      mint: const Color(0xFFE6ECD9),
      peach: const Color(0xFFFFF0D3),
      muted: const Color(0xFF65756B),
      line: const Color(0xFFD9DFD4),
    );
  }
}
