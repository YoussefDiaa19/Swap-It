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
