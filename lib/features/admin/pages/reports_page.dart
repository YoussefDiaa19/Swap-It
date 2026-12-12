import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Reports placeholder page.
///
/// Teammate owner: build the user & listing reports review UI here.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Text(
            'Reports Page',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: SwapColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
