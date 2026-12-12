import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Listings Management placeholder page.
///
/// Teammate owner: build the listing approval & moderation queue UI here.
class ListingsManagementPage extends StatelessWidget {
  const ListingsManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Text(
            'Listings Management',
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
