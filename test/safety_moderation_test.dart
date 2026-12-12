import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_it/core/state/blocked_users_store.dart';
import 'package:swap_it/core/theme/app_theme.dart';
import 'package:swap_it/core/theme/swap_colors.dart';
import 'package:swap_it/features/chat/data/mock_chat_data.dart';
import 'package:swap_it/features/chat/screens/chat_room_screen.dart';
import 'package:swap_it/features/home/item_details_page.dart';
import 'package:swap_it/features/home/models/mock_swap_items.dart';
import 'package:swap_it/features/profile/settings_page.dart';

void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    BlockedUsersStore.instance.clear();
  });

  testWidgets('Listing 3-dots opens Report Listing sheet and shows green success',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ItemDetailsPage(item: mockSwapItems.first),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();

    expect(find.text('Report Listing'), findsOneWidget);
    await tester.tap(find.text('Report Listing'));
    await tester.pumpAndSettle();

    expect(find.text('Suspected scam or fraud'), findsOneWidget);
    await tester.tap(find.text('Suspected scam or fraud'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit Report'));
    await tester.pumpAndSettle();

    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.backgroundColor, SwapColors.success);
    expect(
      find.text('Listing reported successfully. Our safety team will review it.'),
      findsOneWidget,
    );
  });

  testWidgets('Chat Report Messages adds checkboxes only to incoming messages',
      (tester) async {
    _usePhoneSize(tester);
    final conversation = initialConversations.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ChatRoomScreen(conversation: conversation),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Report Messages'));
    await tester.pumpAndSettle();

    final expectedIncomingCount = conversation.messages
        .where((m) => !m.isMe && m.type.name != 'escrowNotice')
        .length;
    expect(find.byType(Checkbox), findsNWidgets(expectedIncomingCount));
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Harassment or abusive language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit Report'));
    await tester.pumpAndSettle();

    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.backgroundColor, SwapColors.success);
    expect(find.byType(Checkbox), findsNothing);
  });

  testWidgets(
      'Blocking in chat greys out chat, shows blocked bar, and unblocks via Settings > Blocked Accounts',
      (tester) async {
    _usePhoneSize(tester);
    final conversation = initialConversations.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ChatRoomScreen(conversation: conversation),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();

    expect(find.text('Block ${conversation.displayName}?'), findsOneWidget);
    await tester.tap(find.text('Block').last);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'You have blocked that person. To unblock, go to Settings > Blocked Accounts.',
      ),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    expect(BlockedUsersStore.instance.isBlocked(conversation.handle), isTrue);

    // Navigate to Settings > Blocked accounts and unblock
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Blocked accounts'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blocked accounts'));
    await tester.pumpAndSettle();

    expect(find.text('Blocked Accounts'), findsOneWidget);
    expect(find.text(conversation.displayName), findsOneWidget);
    expect(find.text('Unblock'), findsOneWidget);

    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();

    expect(find.text('No blocked accounts'), findsOneWidget);
    expect(BlockedUsersStore.instance.isBlocked(conversation.handle), isFalse);
  });
}
