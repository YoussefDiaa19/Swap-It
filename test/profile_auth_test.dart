import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_it/core/theme/app_theme.dart';
import 'package:swap_it/core/widgets/user_avatar.dart';
import 'package:swap_it/features/auth/sign_in_page.dart';
import 'package:swap_it/features/profile/profile_page.dart';
import 'package:swap_it/main.dart';

Widget _wrap(Widget child) =>
    MaterialApp(theme: AppTheme.lightTheme, home: child);

void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('Profile shows header, stats and switches listing tabs',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_wrap(const ProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('@alex_trades'), findsNWidgets(2)); // app bar + header
    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('List New Item'), findsOneWidget);
    expect(find.textContaining('Active Listings', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('(4 shown)', findRichText: true), findsOneWidget);
    expect(find.text('3 OFFERS'), findsOneWidget);

    await tester.tap(find.text('Trading Vault').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('(1 shown)', findRichText: true), findsOneWidget);
    expect(find.text('IN TRADE WITH'), findsOneWidget);

    await tester.ensureVisible(find.text('Trade History').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trade History').first);
    await tester.pumpAndSettle();
    expect(find.text('SWAPPED WITH'), findsOneWidget);
  });

  testWidgets('Drawer opens Settings and Help screens', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_wrap(const ProfilePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('42 Swaps Completed'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('New swap offers'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help & Support'));
    await tester.pumpAndSettle();
    expect(find.text('Frequently asked questions'), findsOneWidget);
  });

  testWidgets('Guest banner opens the sign-in sheet', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(const SwapItApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in to swap'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to SwapIt'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to SwapIt'), findsNothing);
  });

  testWidgets('Home avatar gates guest and opens Profile tab once signed in',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(const SwapItApp());
    await tester.pumpAndSettle();

    // Profile is built off-screen in the IndexedStack, so it's not visible yet.
    expect(find.text('List New Item'), findsNothing);

    // As a guest, tapping the Home avatar prompts Sign In
    await tester.tap(find.byType(UserAvatar).first);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to SwapIt'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'youssefdiaa19@gmail.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();

    // Now signed in, tapping Home avatar switches straight to Profile
    await tester.tap(find.byType(UserAvatar).first);
    await tester.pumpAndSettle();
    expect(find.text('List New Item'), findsOneWidget);
  });

  testWidgets('Sign in validates fields and links to sign up', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(_wrap(const SignInPage()));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to SwapIt'), findsOneWidget);
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });
}
