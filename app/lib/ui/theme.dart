import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/models.dart';
import '../domain/rules.dart';

/// Design tokens. The look follows the new-look spec (2026-12-18,
/// docs/superpowers/specs): a white page, Inter type, one green for the main
/// action, dark chosen chips, solid white surfaces over the map, and status
/// colours.
class K {
  static const surface = Colors.white;
  static const surfaceLow = Color(0xFFF7F8F6);
  static const surfaceMid = Color(0xFFF1F3EF);
  static const surfaceHigh = Color(0xFFE8EBE6);
  static const surfaceHighest = Color(0xFFDDE1DA);
  static const onSurface = Color(0xFF151A14);
  static const onSurfaceVariant = Color(0xFF5B6359);
  static const secondary = Color(0xFF6E766C);

  /// Hints and grey meta text: 4.5:1 on white.
  static const outline = Color(0xFF70796E);
  static const outlineVariant = Color(0xFFE3E7E1);
  static const inverseSurface = Color(0xFF1B2119);

  /// The accent: filled buttons, the selected tab, switches, the logo.
  /// White text on it is 4.6:1, so labels of any size pass.
  static const accent = Color(0xFF358625);

  /// Green for text and small icons on white (5.4:1).
  static const accentInk = Color(0xFF2A7A24);
  static const accentSoft = Color(0xFFEAF5E3);

  /// "Claimed / on the way".
  static const blue = Color(0xFF1D56C4);

  static const night = Color(0xFF0E140D);
  static const nightCard = Color(0xFF182016);
  static const nightLine = Color(0xFF2B3628);

  // Status colours only.
  static const red = Color(0xFFDC2626);
  static const orange = Color(0xFFEA580C);
  static const amber = Color(0xFFD97706);
  static const green = Color(0xFF15803D);

  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);

  static const font = 'Inter';

  static const r8 = BorderRadius.all(Radius.circular(10));
  static const r12 = BorderRadius.all(Radius.circular(14));
  static const r16 = BorderRadius.all(Radius.circular(18));
  static const rCard = BorderRadius.all(Radius.circular(24));

  /// Outlined settings rows.
  static const rRow = BorderRadius.all(Radius.circular(18));

  /// Number tiles (dark text on both passes 12:1).
  static const pastelAmber = Color(0xFFFBE9A6);
  static const pastelGreen = Color(0xFFD9EFCB);
  static const shadow = [
    BoxShadow(color: Color(0x0F151A14), blurRadius: 28, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x08151A14), blurRadius: 4, offset: Offset(0, 1)),
  ];

  /// Smoky frosted glass over the map, light enough to see through and dark
  /// enough for white text even over white map tiles (6.2:1).
  static const glassDark = Color(0xB3192018);
  static const glassLight = Color(0xC7FFFFFF);

  static const fast = Duration(milliseconds: 220);
  static const medium = Duration(milliseconds: 380);
  static const curve = Curves.easeOutCubic;
}

// ---------------------------------------------------------------- status

/// [c] darkened for words and small icons on white or on a pale tint of [c],
/// so coloured text passes 4.5:1 (checked for every status colour).
Color ink(Color c) => Color.lerp(c, Colors.black, 0.25)!;

Color urgencyColor(Urgency u) => switch (u) {
  Urgency.critical => K.red,
  Urgency.urgent => K.orange,
  Urgency.normal => K.amber,
};

IconData urgencyIcon(Urgency u) => switch (u) {
  Urgency.critical => Icons.sos_rounded,
  Urgency.urgent => Icons.priority_high_rounded,
  Urgency.normal => Icons.schedule_rounded,
};

String urgencyLabel(Urgency u) => switch (u) {
  Urgency.critical => 'Critical',
  Urgency.urgent => 'Urgent',
  Urgency.normal => 'Normal',
};

/// The colour of a need on the board: its urgency while open, blue while
/// someone is on it, green when done, grey when cancelled.
Color needColor(Need n, DateTime now) => switch (n.status) {
  NeedStatus.open => urgencyColor(urgencyOf(urgencyScore(n, now))),
  NeedStatus.claimed || NeedStatus.onTheWay => K.blue,
  NeedStatus.done => K.green,
  NeedStatus.cancelled => K.outline,
};

IconData needStatusIcon(Need n, DateTime now) => switch (n.status) {
  NeedStatus.open => urgencyIcon(urgencyOf(urgencyScore(n, now))),
  NeedStatus.claimed || NeedStatus.onTheWay => Icons.directions_run_rounded,
  NeedStatus.done => Icons.check_circle_rounded,
  NeedStatus.cancelled => Icons.history_rounded,
};

String needStatusLabel(Need n, DateTime now) => n.status == NeedStatus.open ? urgencyLabel(urgencyOf(urgencyScore(n, now))) : n.status.label;

Color statusColor(NeedStatus s) => switch (s) {
  NeedStatus.open => K.amber,
  NeedStatus.claimed || NeedStatus.onTheWay => K.blue,
  NeedStatus.done => K.green,
  NeedStatus.cancelled => K.outline,
};

// ---------------------------------------------------------------- theme

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: K.accent,
    onPrimary: Colors.white,
    primaryContainer: K.accentSoft,
    onPrimaryContainer: K.accentInk,
    secondary: K.secondary,
    onSecondary: Colors.white,
    secondaryContainer: K.surfaceMid,
    onSecondaryContainer: K.onSurface,
    error: K.error,
    onError: Colors.white,
    errorContainer: K.errorContainer,
    onErrorContainer: Color(0xFF93000A),
    surface: K.surface,
    onSurface: K.onSurface,
    onSurfaceVariant: K.onSurfaceVariant,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: K.surfaceLow,
    surfaceContainer: K.surfaceMid,
    surfaceContainerHigh: K.surfaceHigh,
    surfaceContainerHighest: K.surfaceHighest,
    outline: K.outline,
    outlineVariant: K.outlineVariant,
    inverseSurface: K.inverseSurface,
    onInverseSurface: Color(0xFFEFF5EC),
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(useMaterial3: true, fontFamily: K.font, colorScheme: scheme);
  final t = base.textTheme;
  const hairline = BorderSide(color: K.outlineVariant);
  return base.copyWith(
    scaffoldBackgroundColor: K.surface,
    textTheme: t.copyWith(
      displaySmall: t.displaySmall?.copyWith(fontSize: 34, height: 40 / 34, fontWeight: FontWeight.w700, letterSpacing: -0.9),
      headlineMedium: t.headlineMedium?.copyWith(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w700, letterSpacing: -0.7),
      headlineSmall: t.headlineSmall?.copyWith(fontSize: 23, height: 28 / 23, fontWeight: FontWeight.w700, letterSpacing: -0.5),
      titleLarge: t.titleLarge?.copyWith(fontSize: 20, height: 25 / 20, fontWeight: FontWeight.w600, letterSpacing: -0.3),
      titleMedium: t.titleMedium?.copyWith(fontSize: 16.5, height: 22 / 16.5, fontWeight: FontWeight.w600, letterSpacing: -0.2),
      titleSmall: t.titleSmall?.copyWith(fontSize: 14.5, height: 20 / 14.5, fontWeight: FontWeight.w600),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 16.5, height: 24 / 16.5, fontWeight: FontWeight.w400),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 15.5, height: 22 / 15.5, fontWeight: FontWeight.w400),
      bodySmall: t.bodySmall?.copyWith(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w400, color: K.onSurfaceVariant),
      labelLarge: t.labelLarge?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
      labelMedium: t.labelMedium?.copyWith(fontSize: 12.5, height: 16 / 12.5, fontWeight: FontWeight.w500),
      labelSmall: t.labelSmall?.copyWith(fontSize: 12, height: 15 / 12, fontWeight: FontWeight.w500, letterSpacing: 0.1),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: K.font, fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: K.onSurface),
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
        disabledBackgroundColor: K.surfaceHigh,
        disabledForegroundColor: K.outline,
        minimumSize: const Size(0, 58),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        iconSize: 22,
        textStyle: const TextStyle(fontFamily: K.font, fontSize: 16.5, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        // The sample's soft "transparent" secondary button: a faint tint, no edge.
        minimumSize: const Size(0, 52),
        backgroundColor: const Color(0x0F151A14),
        foregroundColor: K.onSurface,
        side: BorderSide.none,
        textStyle: const TextStyle(fontFamily: K.font, fontSize: 15, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: K.accentInk,
        textStyle: const TextStyle(fontFamily: K.font, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      // The chosen chip is a dark pill with white words (white on it: 16:1).
      side: WidgetStateBorderSide.resolveWith((states) => states.contains(WidgetState.selected) ? const BorderSide(color: K.inverseSurface) : hairline),
      backgroundColor: Colors.white,
      selectedColor: K.inverseSurface,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        fontFamily: K.font,
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : K.onSurface),
      ),
      secondaryLabelStyle: const TextStyle(fontFamily: K.font, fontSize: 14.5, fontWeight: FontWeight.w500, color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: K.r16, borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: K.r16, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.accent, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.error, width: 1.6),
      ),
      filled: true,
      fillColor: K.surfaceMid,
      hintStyle: TextStyle(color: K.outline, fontWeight: FontWeight.w600),
      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: K.surfaceHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(28))),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: K.inverseSurface,
      // Light green on the dark toast: 9.8:1.
      actionTextColor: Color(0xFF9BD88A),
      contentTextStyle: TextStyle(fontFamily: K.font, fontSize: 14.5, fontWeight: FontWeight.w500, color: Colors.white),
      shape: StadiumBorder(),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: K.accent, linearTrackColor: K.surfaceHigh),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? K.accent : K.surfaceHighest),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: K.accent, thumbColor: K.accent, inactiveTrackColor: K.surfaceHigh),
    dividerTheme: const DividerThemeData(color: K.surfaceHigh, space: 1),
  );
}
