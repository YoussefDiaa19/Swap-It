import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_it/core/theme/app_theme.dart';
import 'package:swap_it/features/admin/admin_nav_wrapper.dart';
import 'package:swap_it/features/admin/pages/broadcast_notification_page.dart';
import 'package:swap_it/features/admin/pages/listings_management_page.dart';
import 'package:swap_it/features/admin/pages/reports_page.dart';
import 'package:swap_it/features/admin/pages/user_management_page.dart';
import 'package:swap_it/features/auth/sign_in_page.dart';
import 'package:swap_it/main.dart';

void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('Admin credentials on SignInPage open AdminNavWrapper',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SignInPage()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@gmail.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '12345678',
    );
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminNavWrapper), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsOneWidget);
  });

  testWidgets('Wrong password for admin does not enter AdminNavWrapper',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SignInPage()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@gmail.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'wrongpass',
    );
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminNavWrapper), findsNothing);
    expect(find.text('Incorrect password for admin account.'), findsOneWidget);
  });

  testWidgets('Admin credentials in Sign-In bottom sheet open AdminNavWrapper',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(const SwapItApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in to swap'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@gmail.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '12345678',
    );
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminNavWrapper), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsOneWidget);
  });

  testWidgets('AdminNavWrapper switches across all 6 admin tabs',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const AdminNavWrapper()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin Dashboard'), findsOneWidget);

    await tester.tap(find.byTooltip('User Management'));
    await tester.pumpAndSettle();
    expect(find.text('User Management'), findsOneWidget);

    await tester.tap(find.byTooltip('Listings Management'));
    await tester.pumpAndSettle();
    expect(find.text('Listings Management'), findsOneWidget);

    await tester.tap(find.byTooltip('Reports Page'));
    await tester.pumpAndSettle();
    expect(find.text('Reports & Moderation'), findsOneWidget);

    await tester.tap(find.byTooltip('Broadcast Notification'));
    await tester.pumpAndSettle();
    expect(find.text('Broadcast Notification'), findsOneWidget);

    await tester.tap(find.byTooltip('My Profile'));
    await tester.pumpAndSettle();
    expect(find.text('@admin'), findsWidgets);
  });

  testWidgets('AdminProfilePage menu opens drawer with Settings and Log Out',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const AdminNavWrapper()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('My Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Push notifications'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);

    await tester.tap(find.text('Log Out').last);
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('User Management searches, updates status and deletes',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const UserManagementPage(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('5 Total Users'), findsOneWidget);

    // Filter by status, then clear it
    await tester.tap(find.byTooltip('Filter by Account Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspended').last);
    await tester.pumpAndSettle();
    expect(find.text('Inspect'), findsOneWidget);
    expect(find.text('Devon Brooks'), findsOneWidget);
    await tester.tap(find.byTooltip('Filter by Account Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();
    expect(find.text('Inspect'), findsNWidgets(5));

    // Search by email, then inspect the only match
    await tester.enterText(find.byType(TextField), 'maya.lin@');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inspect'));
    await tester.pumpAndSettle();
    expect(find.text('Maya Lin'), findsNWidgets(2)); // card + inspector

    // Change status
    await tester.ensureVisible(find.text('Update Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspended').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update Status'));
    await tester.pumpAndSettle();
    expect(find.text('@maya_r is now suspended'), findsOneWidget);

    // Delete
    await tester.ensureVisible(find.text('Delete Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('4 Total Users'), findsOneWidget);
    expect(find.text('Maya Lin'), findsNothing);
  });

  testWidgets('Reports can be dismissed, suspended and deleted',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const ReportsPage()),
    );
    await tester.pumpAndSettle();
    expect(find.text('4 Pending'), findsOneWidget);
    expect(find.text('REPORT INSPECTOR • REP-4092'), findsOneWidget);

    Future<void> tapVisible(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    // Select the second report and dismiss it
    await tapVisible('Leica M6 TTL 35mm Film Body');
    expect(find.text('REPORT INSPECTOR • REP-4088'), findsOneWidget);
    await tapVisible('Dismiss Report');
    expect(find.text('3 Pending'), findsOneWidget);

    // Cancelling keeps the report; confirming resolves it
    await tapVisible('Suspend User');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('3 Pending'), findsOneWidget);
    await tapVisible('Suspend User');
    await tester.tap(find.text('Suspend'));
    await tester.pumpAndSettle();
    expect(find.text('All caught up'), findsOneWidget);

    // Reported messages
    await tapVisible('Reported Messages');
    expect(
      find.text('You are wasting my time, just accept it.'),
      findsOneWidget,
    );
    await tapVisible('Delete User');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('1 Pending'), findsOneWidget);
  });

  testWidgets('Admin user and report pages fit a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final page in const [
      UserManagementPage(),
      ListingsManagementPage(),
      ReportsPage(),
      BroadcastNotificationPage(),
    ]) {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: page),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'Listings Management opens detail page with status-specific actions',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ListingsManagementPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Tapping a pending listing opens dedicated detail page with Approve & Reject
    await tester.tap(find.text('Leica M6 0.72x Black Chrome'));
    await tester.pumpAndSettle();
    expect(find.text('Listing Review'), findsOneWidget);
    expect(find.text('Approve Listing'), findsOneWidget);
    expect(find.text('Reject Listing'), findsOneWidget);

    // Approve it -> Approve button disappears & Unpublish/Reject remains!
    await tester.tap(find.text('Approve Listing'));
    await tester.pumpAndSettle();
    expect(find.text('Approve Listing'), findsNothing);
    expect(find.text('Unpublish / Reject'), findsOneWidget);
  });
}
