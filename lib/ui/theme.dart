// Bum design tokens — ported 1:1 from the web UI's styles.css (PR #1,
// "light theme per Figma"). Change colours here, never inline in screens.
// A dark palette mirrors the tokens for the Settings theme switch.

import 'package:material_ui/material_ui.dart';

/// Overall theme mode, toggled from Settings.
enum AppThemeMode { system, light, dark }

/// The palette of the active mode: screens read these instead of the
/// old static AppColors so both themes work without touching layouts.
class AppPalette {
  final Color bg, card, text, textDim, accent, accentLight, border;
  final Color inputFill, placeholder, disabled, danger;
  const AppPalette({
    required this.bg,
    required this.card,
    required this.text,
    required this.textDim,
    required this.accent,
    required this.accentLight,
    required this.border,
    required this.inputFill,
    required this.placeholder,
    required this.disabled,
    required this.danger,
  });
}

/// Light palette — exactly the old AppColors values (Figma port).
const lightPalette = AppPalette(
  bg: Color(0xFFF4F7FB),
  card: Color(0xFFFFFFFF),
  text: Color(0xFF12315C),
  textDim: Color(0xFF6B7B94),
  accent: Color(0xFF2F7FD1),
  accentLight: Color(0xFFE3EFFB),
  border: Color(0xFFE1E8F0),
  inputFill: Color(0xFFFBFDFF),
  placeholder: Color(0xFF9DB0C8),
  disabled: Color(0xFFB7CBE3),
  danger: Color(0xFFE63946),
);

/// Dark palette — same roles, night-suites.
const darkPalette = AppPalette(
  bg: Color(0xFF14161A),
  card: Color(0xFF1D2026),
  text: Color(0xFFE8EAED),
  textDim: Color(0xFF9AA0A6),
  accent: Color(0xFF6FB1F5),
  accentLight: Color(0xFF243244),
  border: Color(0xFF33363D),
  inputFill: Color(0xFF252932),
  placeholder: Color(0xFF8A93A0),
  disabled: Color(0xFF4A5058),
  danger: Color(0xFFEF5350),
);

class AppColors {
  // Kept for reference/tests: the static light tokens used before the
  // theme switch. Screens should use theme.of(context) palettes.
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
ThemeData buildTheme({bool dark = false}) {
  final p = dark ? darkPalette : lightPalette;
  final scheme = ColorScheme.fromSeed(
    seedColor: p.accent,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    primary: p.accent,
    onPrimary: dark ? const Color(0xFF0D1117) : Colors.white,
    surface: p.card,
    onSurface: p.text,
    error: p.danger,
  );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.radiusSm),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    textTheme: (dark ? ThemeData.dark() : ThemeData.light()).textTheme.apply(
          bodyColor: p.text,
          displayColor: p.text,
        ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      hintStyle: const TextStyle(color: AppColors.placeholder),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: p.accent, width: 2)),
    ),
  );
}
