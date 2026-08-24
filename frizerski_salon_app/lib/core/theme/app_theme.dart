import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF0A0A0A);
  static const foreground = Color(0xFFF9F9F9);
  static const card = Color(0xFF111111);
  static const secondary = Color(0xFF262626);
  static const muted = Color(0xFF262626);
  static const border = Color(0xFF262626);
  static const accent = Color(0xFF262626);
  static const mutedForeground = Color(0xFFA1A1A1);
  static const sidebar = Color(0xFF171717);
  static const sidebarPrimary = Color(0xFF3B82F6);
  static const destructive = Color(0xFFDC2626);
  static const chart1 = Color(0xFF3B82F6);
  static const chart2 = Color(0xFF10B981);
  static const chart3 = Color(0xFFF59E0B);
  static const chart4 = Color(0xFF8B5CF6);
  static const chart5 = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const success = Color(0xFF10B981);
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      visualDensity: VisualDensity.comfortable,
      splashFactory: InkRipple.splashFactory,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.background,
        primary: AppColors.sidebarPrimary,
        secondary: AppColors.secondary,
        error: AppColors.destructive,
        onPrimary: AppColors.foreground,
        onSecondary: AppColors.foreground,
        onSurface: AppColors.foreground,
        outline: AppColors.border,
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          side: BorderSide(
              color: AppColors.border.withValues(alpha: 0.8), width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.sidebar,
        foregroundColor: AppColors.foreground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.sidebar,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.secondary.withValues(alpha: 0.6),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.sidebarPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.destructive),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.destructive, width: 1.5),
        ),
        hintStyle: const TextStyle(color: AppColors.mutedForeground),
        labelStyle: const TextStyle(color: AppColors.mutedForeground),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.sidebarPrimary,
          foregroundColor: AppColors.foreground,
          elevation: 2,
          shadowColor: AppColors.sidebarPrimary.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.foreground,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.sidebarPrimary,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.sidebarPrimary;
          }
          return AppColors.mutedForeground;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.sidebarPrimary.withValues(alpha: 0.4);
          }
          return AppColors.secondary;
        }),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
            color: AppColors.foreground,
            fontSize: 32,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5),
        displayMedium: TextStyle(
            color: AppColors.foreground,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5),
        headlineLarge: TextStyle(
            color: AppColors.foreground,
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3),
        headlineMedium: TextStyle(
            color: AppColors.foreground,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2),
        headlineSmall: TextStyle(
            color: AppColors.foreground,
            fontSize: 18,
            fontWeight: FontWeight.w600),
        titleLarge: TextStyle(
            color: AppColors.foreground,
            fontSize: 16,
            fontWeight: FontWeight.w600),
        titleMedium: TextStyle(
            color: AppColors.foreground,
            fontSize: 14,
            fontWeight: FontWeight.w500),
        titleSmall: TextStyle(
            color: AppColors.foreground,
            fontSize: 12,
            fontWeight: FontWeight.w500),
        bodyLarge:
            TextStyle(color: AppColors.foreground, fontSize: 16),
        bodyMedium:
            TextStyle(color: AppColors.foreground, fontSize: 14),
        bodySmall:
            TextStyle(color: AppColors.mutedForeground, fontSize: 12),
        labelLarge: TextStyle(
            color: AppColors.foreground,
            fontSize: 14,
            fontWeight: FontWeight.w500),
        labelMedium: TextStyle(
            color: AppColors.mutedForeground,
            fontSize: 12),
        labelSmall: TextStyle(
            color: AppColors.mutedForeground,
            fontSize: 10),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.sidebarPrimary,
        unselectedLabelColor: AppColors.mutedForeground,
        indicatorColor: AppColors.sidebarPrimary,
        dividerColor: AppColors.border,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.secondary,
        labelStyle: const TextStyle(color: AppColors.foreground, fontSize: 12),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      iconTheme: const IconThemeData(color: AppColors.mutedForeground),
      listTileTheme: const ListTileThemeData(
        textColor: AppColors.foreground,
        iconColor: AppColors.mutedForeground,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.card,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.secondary,
        contentTextStyle: TextStyle(color: AppColors.foreground),
      ),
    );
  }
}
