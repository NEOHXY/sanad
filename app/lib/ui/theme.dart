import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/models.dart';
import '../domain/rules.dart';

/// Design tokens: a calm grey-white base with ink text and one deep blue
/// accent, so urgency colours are the only strong colour on screen.
class K {
  static const ink = Color(0xFF111418);
  static const inkSoft = Color(0xFF59606A);
  static const outline = Color(0xFF8C929B);
  static const line = Color(0xFFDADEE3);
  static const page = Color(0xFFF3F5F7);
  static const tint = Color(0xFFE9ECF0);
  static const accent = Color(0xFF0B4A8B);
  static const accentSoft = Color(0xFFE3EDF8);

  static const red = Color(0xFFDC2626);
  static const orange = Color(0xFFEA580C);
  static const amber = Color(0xFFCA8A04);
  static const green = Color(0xFF15803D);
  static const grey = Color(0xFF6B717B);

  static const r12 = BorderRadius.all(Radius.circular(12));
  static const r16 = BorderRadius.all(Radius.circular(16));
  static const rCard = BorderRadius.all(Radius.circular(20));
}

Color urgencyColor(Urgency u) => switch (u) {
  Urgency.critical => K.red,
  Urgency.high => K.orange,
  Urgency.medium => K.amber,
  Urgency.low => K.grey,
};

String urgencyLabel(Urgency u) => switch (u) {
  Urgency.critical => 'Critical',
  Urgency.high => 'High',
  Urgency.medium => 'Medium',
  Urgency.low => 'Low',
};

Color statusColor(NeedStatus s) => switch (s) {
  NeedStatus.open => K.ink,
  NeedStatus.claimed => K.accent,
  NeedStatus.onTheWay => K.accent,
  NeedStatus.done => K.green,
  NeedStatus.cancelled => K.grey,
};

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: K.accent,
    onPrimary: Colors.white,
    primaryContainer: K.accentSoft,
    onPrimaryContainer: K.accent,
    secondary: K.inkSoft,
    onSecondary: Colors.white,
    secondaryContainer: K.tint,
    onSecondaryContainer: K.ink,
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    surface: K.page,
    onSurface: K.ink,
    onSurfaceVariant: K.inkSoft,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFF1F3F6),
    surfaceContainer: Color(0xFFEBEEF2),
    surfaceContainerHigh: Color(0xFFE3E7EC),
    surfaceContainerHighest: Color(0xFFDADFE5),
    outline: K.outline,
    outlineVariant: K.line,
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(useMaterial3: true, fontFamily: 'Inter', colorScheme: scheme);
  final t = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: K.page,
    textTheme: t.copyWith(
      headlineSmall: t.headlineSmall?.copyWith(fontSize: 24, height: 30 / 24, fontWeight: FontWeight.w600, letterSpacing: -0.5),
      titleLarge: t.titleLarge?.copyWith(fontSize: 19, height: 24 / 19, fontWeight: FontWeight.w600, letterSpacing: -0.2),
      titleMedium: t.titleMedium?.copyWith(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w600),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 15, height: 22 / 15),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 14, height: 20 / 14),
      bodySmall: t.bodySmall?.copyWith(fontSize: 13, height: 18 / 13, color: K.inkSoft),
      labelLarge: t.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      backgroundColor: K.page,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: K.ink),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: K.rCard),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: K.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 54),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 54),
        backgroundColor: Colors.white,
        foregroundColor: K.ink,
        side: const BorderSide(color: K.line),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: K.accent,
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: const BorderSide(color: K.line),
      backgroundColor: Colors.white,
      selectedColor: K.accentSoft,
      checkmarkColor: K.accent,
      labelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: K.ink),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.ink, width: 1.2),
      ),
      filled: true,
      fillColor: Colors.white,
      hintStyle: TextStyle(color: K.outline),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: K.accentSoft,
      surfaceTintColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? K.ink : K.inkSoft,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? K.accent : K.inkSoft)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: Colors.white,
        selectedBackgroundColor: K.ink,
        selectedForegroundColor: Colors.white,
        foregroundColor: K.ink,
        side: const BorderSide(color: K.line),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: K.ink, shape: StadiumBorder()),
    dividerTheme: const DividerThemeData(color: K.line, space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
  );
}
