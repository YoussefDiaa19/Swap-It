import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Admin Dashboard placeholder page.
///
/// Teammate owner: build the Admin Dashboard & Statistics UI here.
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Text(
            'Admin Dashboard',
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
