import 'package:flutter/material.dart';

/// Neutral "ink" palette used by the monochrome screens in the design
/// (home feed, profile, auth). Kept separate from [AppTheme] so the
/// screens built from the mockups share the exact same greys.
class SwapColors {
  SwapColors._();

  static const Color ink = Color(0xFF111827); // Primary text / black buttons
  static const Color inkSoft = Color(0xFF374151); // Secondary dark text
  static const Color muted = Color(0xFF6B7280); // Labels, captions
  static const Color subtle = Color(0xFF9CA3AF); // Hints, inactive icons
  static const Color fill = Color(0xFFF3F4F6); // Input + chip backgrounds
  static const Color border = Color(0xFFE5E7EB); // Hairline borders
  static const Color danger = Color(0xFFDC2626); // Log out / destructive
  static const Color success = Color(0xFF15803D); // Completed swaps
  static const Color warning = Color(0xFFB45309); // Pending trades
}

/// Theme-aware monochrome color palette registered on [ThemeData] via
/// [ThemeExtension] so widgets adapt automatically to Light and Dark modes.
class SwapPalette extends ThemeExtension<SwapPalette> {
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color fill;
  final Color border;
  final Color borderStrong;
  final Color ink;
  final Color onInk;
  final Color inkSoft;
  final Color muted;
  final Color subtle;
  final Color danger;
  final Color dangerFill;
  final Color dangerBorder;
  final Color success;
  final Color successFill;
  final Color warning;
  final Color warningFill;

  const SwapPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.fill,
    required this.border,
    required this.borderStrong,
    required this.ink,
    required this.onInk,
    required this.inkSoft,
    required this.muted,
    required this.subtle,
    required this.danger,
    required this.dangerFill,
    required this.dangerBorder,
    required this.success,
    required this.successFill,
    required this.warning,
    required this.warningFill,
  });

  // Monochrome palette preset for Light Mode.
  static const SwapPalette light = SwapPalette(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF9FAFB),
    fill: SwapColors.fill,
    border: SwapColors.border,
    borderStrong: Color(0xFFD1D5DB),
    ink: SwapColors.ink,
    onInk: Color(0xFFFFFFFF),
    inkSoft: SwapColors.inkSoft,
    muted: SwapColors.muted,
    subtle: SwapColors.subtle,
    danger: SwapColors.danger,
    dangerFill: Color(0xFFFEF2F2),
    dangerBorder: Color(0xFFFECACA),
    success: SwapColors.success,
    successFill: Color(0xFFECFDF5),
    warning: SwapColors.warning,
    warningFill: Color(0xFFFEF3C7),
  );

  // Monochrome palette preset for Dark Mode (inverts ink & onInk for readable buttons).
  static const SwapPalette dark = SwapPalette(
    background: Color(0xFF0B0D11),
    surface: Color(0xFF14171E),
    surfaceAlt: Color(0xFF1B1F28),
    fill: Color(0xFF232833),
    border: Color(0xFF2C323F),
    borderStrong: Color(0xFF3C4454),
    ink: Color(0xFFF3F4F6),
    onInk: Color(0xFF111827),
    inkSoft: Color(0xFFD1D5DB),
    muted: Color(0xFF9CA3AF),
    subtle: Color(0xFF6B7280),
    danger: Color(0xFFF87171),
    dangerFill: Color(0xFF3B1518),
    dangerBorder: Color(0xFF7F1D1D),
    success: Color(0xFF4ADE80),
    successFill: Color(0xFF0F2E1D),
    warning: Color(0xFFFBBF24),
    warningFill: Color(0xFF34240B),
  );

  /// Looks up the active Light/Dark [SwapPalette] attached to the current [Theme].
  static SwapPalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<SwapPalette>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  SwapPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? fill,
    Color? border,
    Color? borderStrong,
    Color? ink,
    Color? onInk,
    Color? inkSoft,
    Color? muted,
    Color? subtle,
    Color? danger,
    Color? dangerFill,
    Color? dangerBorder,
    Color? success,
    Color? successFill,
    Color? warning,
    Color? warningFill,
  }) {
    return SwapPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      fill: fill ?? this.fill,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      ink: ink ?? this.ink,
      onInk: onInk ?? this.onInk,
      inkSoft: inkSoft ?? this.inkSoft,
      muted: muted ?? this.muted,
      subtle: subtle ?? this.subtle,
      danger: danger ?? this.danger,
      dangerFill: dangerFill ?? this.dangerFill,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      success: success ?? this.success,
      successFill: successFill ?? this.successFill,
      warning: warning ?? this.warning,
      warningFill: warningFill ?? this.warningFill,
    );
  }

  @override
  SwapPalette lerp(ThemeExtension<SwapPalette>? other, double t) {
    if (other is! SwapPalette) return this;
    return SwapPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerFill: Color.lerp(dangerFill, other.dangerFill, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      success: Color.lerp(success, other.success, t)!,
      successFill: Color.lerp(successFill, other.successFill, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningFill: Color.lerp(warningFill, other.warningFill, t)!,
    );
  }
}

/// Concise accessor so any widget can write `context.swapColors.surface`, etc.
extension SwapThemeContext on BuildContext {
  SwapPalette get swapColors => SwapPalette.of(this);
}
