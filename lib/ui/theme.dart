// Bum design tokens — ported 1:1 from the web UI's styles.css (PR #1,
// "light theme per Figma"). Change colours here, never inline in screens.

import 'package:material_ui/material_ui.dart';

class AppColors {
  static const bg = Color(0xFFF4F7FB);
  static const card = Color(0xFFFFFFFF);
  static const navy = Color(0xFF12315C); // headings / primary text
  static const textDim = Color(0xFF6B7B94);
  static const accent = Color(0xFF2F7FD1);
  static const accentLight = Color(0xFFE3EFFB);
  static const border = Color(0xFFE1E8F0);
  static const inputFill = Color(0xFFFBFDFF);
  static const placeholder = Color(0xFF9DB0C8);
  static const disabled = Color(0xFFB7CBE3);
  static const danger = Color(0xFFE63946);
  static const bannerBg = Color(0xFFFFF7E0);
  static const bannerEdge = Color(0xFFE8B931);
  static const bannerText = Color(0xFF6B5514);

  /// Warm secondary accent (amber) for secondary actions — "Show on map",
  /// "New search" — so the app isn't all blue. Complements the blue
  /// primary; same family as the arrival flag's accent gold.
  static const accent2 = Color(0xFFE8A13C);
  static const accent2Light = Color(0xFFFDF3E0);
  static const accent2Ink = Color(0xFF7A5215); // text on amberLight
}

class AppSizes {
  static const radius = 16.0;
  static const radiusSm = 10.0;
  static const gap = 14.0;
  static const maxWidth = 480.0; // the web layout is a 480px column
}

/// Soft card shadow used by every card on the web UI.
const cardShadow = [
  BoxShadow(color: Color(0x0F12315C), blurRadius: 8, offset: Offset(0, 2)),
];

BoxDecoration cardDecoration({double radius = AppSizes.radius}) => BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: cardShadow,
    );

/// Route colour always comes from the data layer (CONTRACT.md §3).
Color hexColor(String hex) =>
    Color(int.parse(hex.replaceFirst('#', ''), radix: 16) | 0xFF000000);

/// 12-hour clock, as on the web UI: "8:15 AM".
String clockOf(DateTime t) {
  final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final mm = t.minute.toString().padLeft(2, '0');
  return '$h12:$mm ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Light/dark ThemeData for the two modes. `dark` is the on/off flag; the
/// palette + Material scheme come from it.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    surface: AppColors.card,
    onSurface: AppColors.navy,
    error: AppColors.danger,
  );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.radiusSm),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: ThemeData.light().textTheme.apply(
          bodyColor: AppColors.navy,
          displayColor: AppColors.navy,
        ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      hintStyle: const TextStyle(color: AppColors.placeholder),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.accent, width: 2)),
    ),
  );
}
