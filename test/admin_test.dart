import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_it/core/theme/app_theme.dart';
import 'package:swap_it/features/admin/admin_nav_wrapper.dart';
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
    expect(find.text('Reports Page'), findsOneWidget);

    await tester.tap(find.byTooltip('Broadcast Notification'));
    await tester.pumpAndSettle();
    expect(find.text('Broadcast Notification'), findsOneWidget);

    await tester.tap(find.byTooltip('My Profile'));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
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
    expect(find.text('New swap offers'), findsOneWidget);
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
}
