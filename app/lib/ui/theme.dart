import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/models.dart';
import '../domain/rules.dart';

/// Design tokens from DESIGN.md (carried over from AWASBOT): a calm grey-white
/// page, one navy accent, and status colours as the only other strong colour.
class K {
  static const surface = Color(0xFFF3F5F7);
  static const surfaceLow = Color(0xFFF1F3F6);
  static const surfaceMid = Color(0xFFEBEEF2);
  static const surfaceHigh = Color(0xFFE3E7EC);
  static const surfaceHighest = Color(0xFFDADFE5);
  static const onSurface = Color(0xFF111418);
  static const onSurfaceVariant = Color(0xFF59606A);
  static const secondary = Color(0xFF6B717B);
  static const outline = Color(0xFF8C929B);
  static const outlineVariant = Color(0xFFDADEE3);
  static const inverseSurface = Color(0xFF1C2026);

  /// The accent: filled buttons, the selected tab, switches, the logo.
  static const navy = Color(0xFF0B4A8B);
  static const navySoft = Color(0xFFE3EDF8);

  /// Links, counts, progress, and "claimed / on the way".
  static const blue = Color(0xFF1D56C4);

  static const skyTop = Color(0xFFD3E6FB);
  static const skyMid = Color(0xFFE8F2FD);
  static const glass = Color(0xE6FFFFFF);
  static const glassEdge = Color(0xB3FFFFFF);

  static const night = Color(0xFF0B1220);
  static const nightCard = Color(0xFF131C2E);
  static const nightLine = Color(0xFF26334D);

  // Status colours only.
  static const red = Color(0xFFDC2626);
  static const orange = Color(0xFFEA580C);
  static const amber = Color(0xFFD97706);
  static const green = Color(0xFF15803D);

  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);

  static const r8 = BorderRadius.all(Radius.circular(8));
  static const r12 = BorderRadius.all(Radius.circular(12));
  static const r16 = BorderRadius.all(Radius.circular(16));
  static const rCard = BorderRadius.all(Radius.circular(22));
  static const shadow = [BoxShadow(color: Color(0x0D111418), blurRadius: 24, offset: Offset(0, 8))];

  static const fast = Duration(milliseconds: 220);
  static const medium = Duration(milliseconds: 380);
  static const curve = Curves.easeOutCubic;
}

// ---------------------------------------------------------------- status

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
    primary: K.navy,
    onPrimary: Colors.white,
    primaryContainer: K.navySoft,
    onPrimaryContainer: K.navy,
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
    onInverseSurface: Color(0xFFEAF1FF),
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(useMaterial3: true, fontFamily: 'Inter', colorScheme: scheme);
  final t = base.textTheme;
  final hairline = BorderSide(color: K.outlineVariant.withValues(alpha: 0.7));
  return base.copyWith(
    scaffoldBackgroundColor: K.surface,
    textTheme: t.copyWith(
      displaySmall: t.displaySmall?.copyWith(fontSize: 36, height: 44 / 36, fontWeight: FontWeight.w400, letterSpacing: -1.2),
      headlineMedium: t.headlineMedium?.copyWith(fontSize: 30, height: 36 / 30, fontWeight: FontWeight.w400, letterSpacing: -0.9),
      headlineSmall: t.headlineSmall?.copyWith(fontSize: 24, height: 30 / 24, fontWeight: FontWeight.w400, letterSpacing: -0.5),
      titleLarge: t.titleLarge?.copyWith(fontSize: 19, height: 24 / 19, fontWeight: FontWeight.w500, letterSpacing: -0.2),
      titleMedium: t.titleMedium?.copyWith(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w500),
      titleSmall: t.titleSmall?.copyWith(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w500),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 15, height: 22 / 15),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 14, height: 20 / 14),
      bodySmall: t.bodySmall?.copyWith(fontSize: 13, height: 18 / 13, color: K.onSurfaceVariant),
      labelLarge: t.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
      labelMedium: t.labelMedium?.copyWith(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500),
      labelSmall: t.labelSmall?.copyWith(fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w500, letterSpacing: 0.2),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w500, letterSpacing: -0.3, color: K.onSurface),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: K.rCard),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: K.navy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: K.surfaceHigh,
        disabledForegroundColor: K.outline,
        minimumSize: const Size(0, 54),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w500),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        backgroundColor: Colors.white,
        foregroundColor: K.onSurface,
        side: hairline,
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: K.blue,
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      // A navy edge on the selected chip, so the choice is clear at a glance.
      side: WidgetStateBorderSide.resolveWith((states) => states.contains(WidgetState.selected) ? const BorderSide(color: K.navy, width: 1.5) : hairline),
      backgroundColor: Colors.white,
      selectedColor: K.navySoft,
      labelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: K.onSurface),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: K.r16, borderSide: hairline),
      enabledBorder: OutlineInputBorder(borderRadius: K.r16, borderSide: hairline),
      focusedBorder: const OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.onSurface, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.error.withValues(alpha: 0.5)),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: K.r16,
        borderSide: BorderSide(color: K.error, width: 1.5),
      ),
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: K.outline),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: K.inverseSurface, shape: StadiumBorder()),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: K.blue, linearTrackColor: K.surfaceHigh),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? K.navy : K.outlineVariant),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: K.navy, thumbColor: K.navy, inactiveTrackColor: K.surfaceHigh),
    dividerTheme: DividerThemeData(color: K.outlineVariant.withValues(alpha: 0.5), space: 1),
  );
}
