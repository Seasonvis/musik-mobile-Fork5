import 'package:flutter/material.dart';

/// Mobile adaptation of the server's Nord (`blakaut.css`) design tokens.
class MusikColors {
  static const bg = Color(0xFF090B10);
  static const bg2 = Color(0xFF14171C);
  static const fg = Color(0xFFEEF2F8);
  static const fgSoft = Color(0xFFCBD2DC);
  static const muted = Color(0xFF9BA7B8);
  static const accent = Color(0xFF78879A);
  static const accent2 = Color(0xFFAAB4C1);
  static const onAccent = Color(0xFF07111F);
  static const danger = Color(0xFFBF616A);
  static const line = Color(0x242FB6DA);
  static const lineSoft = Color(0x172FB6DA);
  static const surface = Color(0xD613171E);
  static const surfaceStrong = Color(0xF21A1F28);
  static const surfaceHigh = Color(0x262D3138);
  static const control = Color(0xFF23262B);
}

class MusikMotion {
  static const fast = Duration(milliseconds: 180);
  static const normal = Duration(milliseconds: 350);
  static const slow = Duration(milliseconds: 520);
  static const arrival = Duration(milliseconds: 420);
  static const calm = Curves.easeOutCubic;
  static const emphasized = Cubic(0.2, 0.8, 0.2, 1);

  static Duration duration(BuildContext context, Duration value) {
    final media = MediaQuery.maybeOf(context);
    return media?.disableAnimations == true ? Duration.zero : value;
  }
}

ThemeData buildMusikTheme() {
  const display = 'Syne';
  const body = 'Manrope';

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.transparent,
    fontFamily: body,
    splashFactory: InkSparkle.splashFactory,
    colorScheme: const ColorScheme.dark(
      surface: MusikColors.bg2,
      surfaceContainer: MusikColors.surface,
      surfaceContainerHigh: MusikColors.surfaceStrong,
      primary: MusikColors.accent,
      secondary: MusikColors.accent2,
      error: MusikColors.danger,
      onPrimary: MusikColors.onAccent,
      onSecondary: MusikColors.onAccent,
      onSurface: MusikColors.fg,
      outline: MusikColors.line,
      outlineVariant: MusikColors.lineSoft,
    ),
  );

  final text = base.textTheme.apply(
    bodyColor: MusikColors.fg,
    displayColor: MusikColors.fg,
    fontFamily: body,
  );

  TextStyle displayStyle(TextStyle? s, {FontWeight? w, double? size}) =>
      (s ?? const TextStyle()).copyWith(
        fontFamily: display,
        fontWeight: w,
        fontSize: size,
        color: MusikColors.fg,
        letterSpacing: -0.45,
      );

  const border = BorderSide(color: MusikColors.line);
  final radius = BorderRadius.circular(13);

  return base.copyWith(
    textTheme: text.copyWith(
      displayLarge: displayStyle(text.displayLarge, w: FontWeight.w800),
      displayMedium: displayStyle(text.displayMedium, w: FontWeight.w800),
      headlineLarge: displayStyle(text.headlineLarge, w: FontWeight.w800),
      headlineMedium: displayStyle(text.headlineMedium, w: FontWeight.w700),
      headlineSmall: displayStyle(text.headlineSmall, w: FontWeight.w700),
      titleLarge: displayStyle(text.titleLarge, w: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MusikColors.bg.withValues(alpha: 0.72),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      iconTheme: const IconThemeData(color: MusikColors.fgSoft),
      actionsIconTheme: const IconThemeData(color: MusikColors.fgSoft),
      titleTextStyle: displayStyle(
        null,
        w: FontWeight.w800,
        size: 26,
      ).copyWith(letterSpacing: -1.2),
    ),
    cardTheme: CardThemeData(
      color: MusikColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: border,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: MusikColors.line,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MusikColors.surfaceStrong,
      labelStyle: const TextStyle(color: MusikColors.muted),
      hintStyle: const TextStyle(color: MusikColors.muted, fontFamily: body),
      border: OutlineInputBorder(borderRadius: radius, borderSide: border),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: border,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: MusikColors.accent2, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: MusikColors.danger),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? MusikColors.accent.withValues(alpha: 0.36)
              : MusikColors.accent,
        ),
        foregroundColor: const WidgetStatePropertyAll(MusikColors.onAccent),
        overlayColor: WidgetStatePropertyAll(
          MusikColors.accent2.withValues(alpha: 0.18),
        ),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: body, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MusikColors.fg,
        side: border,
        backgroundColor: MusikColors.control.withValues(alpha: 0.84),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: MusikColors.accent2),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: MusikColors.fgSoft,
        highlightColor: MusikColors.surfaceHigh,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xF21B1D21),
      surfaceTintColor: Colors.transparent,
      indicatorColor: MusikColors.accent.withValues(alpha: 0.18),
      shadowColor: Colors.black.withValues(alpha: 0.38),
      elevation: 8,
      height: 66,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? MusikColors.fg
              : MusikColors.muted,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: body,
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? MusikColors.fg : MusikColors.muted,
        );
      }),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0xFF2B3038)
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? MusikColors.fg
              : MusikColors.muted,
        ),
        side: const WidgetStatePropertyAll(border),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        ),
        animationDuration: MusikMotion.slow,
      ),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: MusikColors.accent,
      inactiveTrackColor: MusikColors.line,
      thumbColor: MusikColors.accent2,
      overlayColor: Color(0x2878879A),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: MusikColors.accent,
      linearTrackColor: MusikColors.line,
      circularTrackColor: MusikColors.line,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: MusikColors.surfaceStrong,
      contentTextStyle: const TextStyle(
        color: MusikColors.fg,
        fontFamily: body,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: border,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: MusikColors.surfaceStrong,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: MusikColors.accent,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: MusikColors.fgSoft,
      textColor: MusikColors.fg,
    ),
  );
}
