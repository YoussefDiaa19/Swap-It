import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// The stat boxes (LISTED / SWAPS) shown below the profile header.
class ProfileStatsRow extends StatelessWidget {
  final int listedCount;
  final int swapsCount;

  const ProfileStatsRow({
    super.key,
    required this.listedCount,
    required this.swapsCount,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final valueStyle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w800,
      color: c.ink,
    );

    return Row(
      children: [
        _StatBox(
          value: Text('$listedCount', style: valueStyle),
          label: 'LISTED',
        ),
        const SizedBox(width: 10),
        _StatBox(
          value: Text('$swapsCount', style: valueStyle),
          label: 'SWAPS',
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final Widget value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Expanded(
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: c.fill,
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
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: c.muted,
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
