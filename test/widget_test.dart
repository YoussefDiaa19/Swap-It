import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_it/main.dart';

void main() {
  testWidgets(
      'SwapIt guest mode gates protected actions and unlocks all tabs after sign in',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SwapItApp());
    await tester.pumpAndSettle();

    // Verify initial Home screen elements for guest
    expect(find.text('SwapIt'), findsOneWidget);
    expect(find.text('SWAPIT'), findsOneWidget);
    expect(find.text('6 ITEMS LISTED TODAY'), findsOneWidget);
    expect(find.text('Recent Drops'), findsOneWidget);
    expect(find.text('Sign in to swap'), findsOneWidget);

    // Navigation tabs present
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('CHAT'), findsOneWidget);
    expect(find.text('FAVORITES'), findsOneWidget);
    expect(find.text('PROFILE'), findsOneWidget);

    // Tapping CHAT as guest opens Sign In screen
    await tester.tap(find.text('CHAT'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to SwapIt'), findsOneWidget);

    // Close Sign In sheet back to Home
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Home filter button opens real Filter & Sort sheet
    await tester.tap(find.textContaining('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Filter & Sort'), findsOneWidget);
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    // Tap Leica M6 to view Item Details cleanly as guest
    await tester.tap(find.text('Leica M6...'));
    await tester.pumpAndSettle();
    expect(find.text('Item Details'), findsOneWidget);
    expect(find.text('Leica M6 0.72x Black Chrome'), findsOneWidget);
    expect(find.text('Propose a Swap'), findsOneWidget);

    // Tapping "Propose a Swap" as guest prompts Sign In first
    await tester.tap(find.text('Propose a Swap'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to SwapIt'), findsOneWidget);

    // Sign in as normal user -> automatically proceeds to the Propose a Swap sheet!
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'youssefdiaa19@gmail.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();

    expect(find.text('Choose from "My Listed Items"'), findsOneWidget);

    await tester.tap(find.text('Continue with Proposal'));
    await tester.pumpAndSettle();
    expect(find.text('SWAP PROPOSAL OFFER'), findsWidgets);

    // Back from ChatRoomScreen -> ItemDetailsPage -> Home
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Recent Drops'), findsOneWidget);

    // Signed-in user can freely switch tabs
    await tester.tap(find.text('CHAT'));
    await tester.pumpAndSettle();
    expect(find.text('MESSAGES INBOX'), findsOneWidget);

    await tester.tap(find.text('FAVORITES'));
    await tester.pumpAndSettle();
    expect(find.text('Favorites'), findsOneWidget);

    await tester.tap(find.text('PROFILE'));
    await tester.pumpAndSettle();
    expect(find.text('List New Item'), findsOneWidget);
  });
}
