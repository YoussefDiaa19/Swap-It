import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// The four stat boxes (LISTED / SWAPS / REVS / ESCROW) and the
/// "100% Escrow Protection Verified · LEVEL 3" strip underneath.
class ProfileStatsRow extends StatelessWidget {
  final int listedCount;
  final int swapsCount;
  final double rating;
  final int reviewsCount;
  final bool escrowVerified;
  final int trustLevel;

  const ProfileStatsRow({
    super.key,
    required this.listedCount,
    required this.swapsCount,
    required this.rating,
    required this.reviewsCount,
    required this.escrowVerified,
    required this.trustLevel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            _StatBox(value: Text('$listedCount', style: _valueStyle), label: 'LISTED'),
            const SizedBox(width: 8),
            _StatBox(value: Text('$swapsCount', style: _valueStyle), label: 'SWAPS'),
            const SizedBox(width: 8),
            _StatBox(
              value: Text('${rating.toStringAsFixed(1)} ★', style: _valueStyle),
              label: '$reviewsCount REVS',
            ),
            const SizedBox(width: 8),
            _StatBox(
              value: Icon(
                escrowVerified ? Icons.verified_user_outlined : Icons.shield_outlined,
                size: 20,
                color: SwapColors.ink,
              ),
              label: 'ESCROW',
            ),
          ],
        ),
        if (escrowVerified) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: SwapColors.fill,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield, size: 16, color: SwapColors.ink),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '100% Escrow Protection Verified',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: SwapColors.ink,
                    ),
                  ),
                ),
                Text(
                  'LEVEL $trustLevel',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: SwapColors.muted,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static const TextStyle _valueStyle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w800,
    color: SwapColors.ink,
  );
}

class _StatBox extends StatelessWidget {
  final Widget value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: SwapColors.fill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            value,
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: SwapColors.muted,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
