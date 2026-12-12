import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Broadcast Notification placeholder page.
///
/// Teammate owner: build the admin broadcast announcements UI here.
class BroadcastNotificationPage extends StatelessWidget {
  const BroadcastNotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Text(
            'Broadcast Notification',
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
