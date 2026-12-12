import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// User Management placeholder page.
///
/// Teammate owner: build the user moderation & account management UI here.
class UserManagementPage extends StatelessWidget {
  const UserManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Text(
            'User Management',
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
