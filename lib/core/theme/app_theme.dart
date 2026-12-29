import 'package:flutter/material.dart';
import 'swap_colors.dart';

/// App-wide Material 3 theme configuration for SwapIt (Light & Dark).
class AppTheme {
  AppTheme._();

  // Brand & Semantic Seed Colors
  static const Color primaryColor = Color(0xFF0F766E); // Deep Teal
  static const Color primaryContainer = Color(0xFFCCFBF1); // Soft Teal
  static const Color secondaryColor = Color(0xFFD97706); // Warm Amber Accent
  static const Color backgroundColor = Color(0xFFF8FAFC); // Light scaffold
  static const Color surfaceColor = Colors.white;
  static const Color textPrimaryColor = Color(0xFF0F172A);
  static const Color textSecondaryColor = Color(0xFF64748B);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color dangerColor = Color(0xFFDC2626);

  /// Light theme adhering to Material 3 guidelines.
  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        palette: SwapPalette.light,
        scaffoldBg: backgroundColor,
      );

  /// Dark theme adhering to Material 3 guidelines.
  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        palette: SwapPalette.dark,
        scaffoldBg: SwapPalette.dark.background,
      );

  /// Shared builder used by both [lightTheme] and [darkTheme] so typography,
  /// borders, switches, dialogs, and custom [SwapPalette] stay in sync.
  static ThemeData _buildTheme({
    required Brightness brightness,
    required SwapPalette palette,
    required Color scaffoldBg,
  }) {
    final isDark = brightness == Brightness.dark;
    // Generate Material 3 palette from our Deep Teal seed color.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? const Color(0xFF2DD4BF) : primaryColor,
      onPrimary: isDark ? const Color(0xFF042F2E) : Colors.white,
      primaryContainer: isDark ? const Color(0xFF134E4A) : primaryContainer,
      onPrimaryContainer: isDark ? const Color(0xFFCCFBF1) : const Color(0xFF115E59),
      secondary: isDark ? const Color(0xFFFBBF24) : secondaryColor,
      onSecondary: isDark ? const Color(0xFF1F1600) : Colors.white,
      surface: palette.surface,
      onSurface: palette.ink,
      onSurfaceVariant: palette.muted,
      outline: palette.border,
      outlineVariant: palette.border,
      error: palette.danger,
      onError: isDark ? const Color(0xFF1F0607) : Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: palette.surface,
        foregroundColor: palette.ink,
        iconTheme: IconThemeData(color: palette.ink),
        titleTextStyle: TextStyle(
          color: palette.ink,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        elevation: 2,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.primary,
            );
          }
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: palette.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: colorScheme.primary);
          }
          return IconThemeData(color: palette.muted);
        }),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: palette.surface,
        elevation: 4,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        titleTextStyle: TextStyle(
          color: palette.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          color: palette.inkSoft,
          fontSize: 14,
          height: 1.4,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        dragHandleColor: palette.borderStrong,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? palette.onInk : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? palette.ink : null,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? palette.ink : palette.border,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
