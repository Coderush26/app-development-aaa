import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'constants.dart';

/// BiteByte theme — dark editorial per DESIGN.md.
class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: Brand.accentFlame,
      onPrimary: Brand.textInverse,
      primaryContainer: Color(0xFFFF6B3D),
      onPrimaryContainer: Brand.textInverse,
      secondary: Brand.accentCitrus,
      onSecondary: Brand.textInverse,
      secondaryContainer: Color(0xFF3F2A00),
      onSecondaryContainer: Brand.accentCitrus,
      tertiary: Brand.accentIce,
      onTertiary: Brand.textInverse,
      surface: Brand.bgPrimary,
      onSurface: Brand.textPrimary,
      surfaceContainer: Brand.bgSurface,
      surfaceContainerHigh: Brand.bgElevated,
      surfaceContainerHighest: Color(0xFF2A2A2A),
      surfaceContainerLow: Color(0xFF121212),
      surfaceContainerLowest: Brand.bgPrimary,
      onSurfaceVariant: Brand.textSecondary,
      outline: Brand.outlineHard,
      outlineVariant: Brand.outlineSoft,
      error: Color(0xFFEF4444),
      onError: Brand.textPrimary,
      inverseSurface: Brand.textPrimary,
      onInverseSurface: Brand.textInverse,
      inversePrimary: Brand.accentFlame,
      shadow: Color(0xCC000000),
      scrim: Color(0xCC000000),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Brand.bgPrimary,
      canvasColor: Brand.bgPrimary,
      dividerColor: Brand.outlineSoft,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Brand.bgPrimary,
        foregroundColor: Brand.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Brand.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          height: 1.1,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      textTheme: _textTheme(base.textTheme),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(56)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return Brand.bgElevated;
            }
            return Brand.accentFlame;
          }),
          foregroundColor: const WidgetStatePropertyAll(Brand.textInverse),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: Brand.outlineHard, width: 1),
          ),
          foregroundColor: const WidgetStatePropertyAll(Brand.textPrimary),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(Brand.accentFlame),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(Brand.textPrimary),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      iconTheme: const IconThemeData(color: Brand.textPrimary, size: 22),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Brand.bgSurface,
        labelStyle: const TextStyle(color: Brand.textSecondary, fontSize: 14),
        hintStyle: const TextStyle(color: Brand.textMuted, fontSize: 14),
        prefixIconColor: Brand.textSecondary,
        suffixIconColor: Brand.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Brand.outlineSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Brand.accentFlame, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Brand.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: Brand.outlineSoft),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Brand.bgElevated,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        titleTextStyle: TextStyle(
          color: Brand.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(
          color: Brand.textSecondary,
          fontSize: 14,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Brand.bgElevated,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: Brand.bgElevated,
        modalElevation: 0,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
        dragHandleColor: Brand.textMuted,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Brand.bgPrimary,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Brand.accentFlame.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: selected ? Brand.accentFlame : Brand.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? Brand.accentFlame : Brand.textSecondary,
            size: 24,
          );
        }),
        height: 68,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Brand.bgElevated,
        contentTextStyle: TextStyle(color: Brand.textPrimary, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Brand.accentFlame,
        linearTrackColor: Brand.outlineSoft,
        circularTrackColor: Brand.outlineSoft,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Brand.bgSurface,
        selectedColor: Brand.accentFlame.withValues(alpha: 0.18),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Brand.textPrimary,
        ),
        side: const BorderSide(color: Brand.outlineSoft),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Brand.accentFlame : Brand.textMuted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
            ? Brand.accentFlame.withValues(alpha: 0.4)
            : Brand.bgElevated),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Brand.accentFlame,
        foregroundColor: Brand.textInverse,
        elevation: 4,
        focusElevation: 4,
        hoverElevation: 4,
        highlightElevation: 8,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: Brand.bgElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Brand.outlineSoft),
        ),
        textStyle: const TextStyle(color: Brand.textPrimary, fontSize: 12),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    return base.copyWith(
      displayLarge: _h(base.displayLarge, 48, FontWeight.w800, -0.6, 1.05),
      displayMedium: _h(base.displayMedium, 40, FontWeight.w800, -0.5, 1.05),
      displaySmall: _h(base.displaySmall, 32, FontWeight.w800, -0.4, 1.1),
      headlineLarge: _h(base.headlineLarge, 28, FontWeight.w800, -0.3, 1.1),
      headlineMedium: _h(base.headlineMedium, 24, FontWeight.w800, -0.3, 1.15),
      headlineSmall: _h(base.headlineSmall, 20, FontWeight.w700, -0.2, 1.2),
      titleLarge: _h(base.titleLarge, 18, FontWeight.w700, -0.1, 1.25),
      titleMedium: _h(base.titleMedium, 16, FontWeight.w700, 0, 1.3),
      titleSmall: _h(base.titleSmall, 14, FontWeight.w600, 0, 1.3),
      bodyLarge: _b(base.bodyLarge, 16, FontWeight.w400, 1.55),
      bodyMedium: _b(base.bodyMedium, 14, FontWeight.w400, 1.5),
      bodySmall: _b(base.bodySmall, 12, FontWeight.w400, 1.4),
      labelLarge: _l(base.labelLarge, 14, FontWeight.w700, 0.1),
      labelMedium: _l(base.labelMedium, 12, FontWeight.w600, 0.4),
      labelSmall: _l(base.labelSmall, 11, FontWeight.w700, 0.6),
    );
  }

  static TextStyle _h(
    TextStyle? base,
    double size,
    FontWeight weight,
    double letter,
    double height,
  ) {
    return (base ?? const TextStyle()).copyWith(
      color: Brand.textPrimary,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letter,
      height: height,
    );
  }

  static TextStyle _b(
    TextStyle? base,
    double size,
    FontWeight weight,
    double height,
  ) {
    return (base ?? const TextStyle()).copyWith(
      color: Brand.textPrimary,
      fontSize: size,
      fontWeight: weight,
      height: height,
    );
  }

  static TextStyle _l(
    TextStyle? base,
    double size,
    FontWeight weight,
    double letter,
  ) {
    return (base ?? const TextStyle()).copyWith(
      color: Brand.textSecondary,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letter,
    );
  }
}
