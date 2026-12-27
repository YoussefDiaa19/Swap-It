import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:swap_it/core/local/drafts_database.dart';
import 'package:swap_it/core/state/auth_provider.dart';
import 'package:swap_it/core/state/chat_provider.dart';
import 'package:swap_it/core/state/drafts_provider.dart';
import 'package:swap_it/core/state/listings_provider.dart';
import 'package:swap_it/core/state/settings_provider.dart';
import 'package:swap_it/core/theme/app_theme.dart';
import 'package:swap_it/features/auth/forgot_password_page.dart';
import 'package:swap_it/features/auth/sign_in_page.dart';
import 'package:swap_it/features/chat/chat_page.dart';
import 'package:swap_it/features/chat/models/chat_models.dart';
import 'package:swap_it/features/chat/screens/chat_room_screen.dart';
import 'package:swap_it/features/home/models/mock_swap_items.dart';
import 'package:swap_it/features/home/models/swap_item.dart';
import 'package:swap_it/features/profile/location_setup_page.dart';
import 'package:swap_it/features/profile/models/my_listing.dart';
import 'package:swap_it/features/profile/saved_drafts_page.dart';
import 'package:swap_it/features/profile/settings_page.dart';
import 'package:swap_it/main.dart';

void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('SignIn hides Apple login and Forgot Password sends reset link',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SignInPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Apple login option removed
    expect(find.textContaining('Apple'), findsNothing);
    expect(find.textContaining('Google'), findsOneWidget);

    await tester.tap(find.text('Forgot?'));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordPage), findsOneWidget);
    expect(find.text('Reset your password'), findsOneWidget);

    await tester.tap(find.text('Send Reset Link'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'trader@swapit.com');
    await tester.tap(find.text('Send Reset Link'));
    await tester.pumpAndSettle();

    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('Back to Sign In'), findsOneWidget);
  });

  testWidgets('Favoriting on Home syncs to Favorites tab when signed in',
      (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(const SwapItApp());
    await tester.pumpAndSettle();

    // Tapping FAVORITES as guest prompts Sign In first
    await tester.tap(find.text('FAVORITES'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'youssefdiaa19@gmail.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();

    // Favorites starts empty
    await tester.tap(find.text('FAVORITES'));
    await tester.pumpAndSettle();
    expect(find.text('No saved items yet'), findsOneWidget);

    // Go back Home and tap the first item's heart icon
    await tester.tap(find.text('HOME'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.favorite_border_rounded).first);
    await tester.pumpAndSettle();

    // Favorites tab now shows the favorited Leica M6 item
    await tester.tap(find.text('FAVORITES'));
    await tester.pumpAndSettle();
    expect(find.text('Leica M6...'), findsOneWidget);
  });

  testWidgets('Local Drafts supports Create, Read, Update, and Delete',
      (tester) async {
    _usePhoneSize(tester);
    final draftsProvider = DraftsProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: draftsProvider),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ListingsProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SavedDraftsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No saved drafts yet'), findsOneWidget);

    // CREATE
    await tester.tap(find.text('Create Draft'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Sony A7 III');
    await tester.tap(find.text('Save Draft'));
    await tester.pumpAndSettle();

    // READ
    expect(find.text('Sony A7 III'), findsOneWidget);

    // UPDATE
    await tester.tap(find.byTooltip('Edit Draft'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Sony A7 IV');
    await tester.tap(find.text('Update Draft'));
    await tester.pumpAndSettle();
    expect(find.text('Sony A7 IV'), findsOneWidget);

    // DELETE
    await tester.tap(find.byTooltip('Delete Draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('No saved drafts yet'), findsOneWidget);
    expect(draftsProvider.drafts, isEmpty);
  });

  test('ListingDraft serializes to/from Map for SQLite storage', () {
    final now = DateTime(2026, 12, 19);
    final draft = ListingDraft(
      id: 7,
      title: 'Fujifilm X100V',
      category: 'Photography',
      condition: 'MINT',
      description: 'Silver body',
      photoPaths: const ['/tmp/cam.jpg'],
      priorities: const ['Leica Q2'],
      cashOffsetAllowed: false,
      updatedAt: now,
    );
    final restored = ListingDraft.fromMap(draft.toMap());
    expect(restored.id, 7);
    expect(restored.title, 'Fujifilm X100V');
    expect(restored.photoPaths, ['/tmp/cam.jpg']);
    expect(restored.priorities, ['Leica Q2']);
    expect(restored.cashOffsetAllowed, isFalse);
  });

  testWidgets('Chat sends messages and persists back to inbox', (tester) async {
    _usePhoneSize(tester);
    final chatProvider = ChatProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: chatProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Marcus Chen'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hey! Still available?');
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pumpAndSettle();
    expect(find.text('Hey! Still available?'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Hey! Still available?'), findsOneWidget);
  });

  test('ListingsProvider supports Create, Read, Favorite, Update, and Delete',
      () async {
    final provider = ListingsProvider();
    final initialCount = provider.feedItems.length;

    final newItem = mockSwapItems.first.copyWith();
    final created = SwapItem(
      id: 'local_test_1',
      title: 'Nintendo Switch OLED',
      shortTitle: 'Switch OLED',
      condition: 'MINT',
      conditionDetail: 'MINT CONDITION',
      location: 'Cairo',
      timeAgo: 'Just now',
      imageUrl: '',
      category: 'Electronics',
      brand: 'Nintendo',
      estimatedValue: '~\$300',
      yearOrModel: '2024',
      description: 'Box included',
      ownerUsername: '@youssef',
      ownerName: 'Youssef',
      memberSince: '2026',
      wishlistSummary: 'Steam Deck',
    );

    // CREATE
    await provider.publishListing(created);
    expect(provider.feedItems.length, initialCount + 1);
    expect(provider.myListings.first.item.id, 'local_test_1');

    // FAVORITE
    await provider.toggleFavorite('local_test_1');
    expect(provider.isFavorite('local_test_1'), isTrue);
    expect(provider.favoriteItems.any((i) => i.id == 'local_test_1'), isTrue);

    // UPDATE
    await provider.updateMyListingStatus(
      provider.myListings.first,
      ListingStatus.swapped,
      tradePartner: newItem.ownerUsername,
    );
    expect(provider.myListings.first.status, ListingStatus.swapped);

    // DELETE
    final removedIdx = provider.removeMyListing(provider.myListings.first);
    expect(removedIdx, 0);
    expect(provider.feedItems.length, initialCount);
  });

  test('Providers start empty with zero placeholders when mock seed is disabled',
      () {
    final listings = ListingsProvider(seedWithMockData: false);
    final chats = ChatProvider(seedWithMockData: false);

    expect(listings.feedItems, isEmpty);
    expect(listings.myListings, isEmpty);
    expect(chats.conversations, isEmpty);
  });

  test('Inquiry chat starts with no pending offer; only recipient can respond',
      () async {
    final chats = ChatProvider(seedWithMockData: false);
    final conv = await chats.startOrOpenSwapChat(mockSwapItems.first);
    expect(conv, isNotNull);
    expect(conv!.activeOffer, isNull);
    expect(conv.isPendingOffer, isFalse);

    // Send a single message -> appears once, never duplicated
    await chats.sendMessage(conversation: conv, text: 'Hello there!');
    final updated = chats.findById(conv.id)!;
    expect(updated.messages.where((m) => m.text == 'Hello there!').length, 1);

    // Offer sent by user A cannot be accepted/declined by user A
    const sentOffer = SwapOffer(
      id: 'o1',
      proposedByUserId: 'user_a',
      offeringTitle: 'My Camera',
      offeringSubtitle: 'MINT',
      requestingTitle: 'Leica M6',
      requestingSubtitle: 'MINT',
    );
    expect(sentOffer.canRespond('user_a'), isFalse);
    expect(sentOffer.canWithdraw('user_a'), isTrue);
    expect(sentOffer.canRespond('user_b'), isTrue);
  });

  testWidgets('LocationSetupPage lets user pick Egypt city and area',
      (tester) async {
    _usePhoneSize(tester);
    final auth = AuthProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LocationSetupPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Location'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cairo').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nasr City').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();
    expect(auth.currentUser.location, 'Nasr City, Cairo');
  });

  test('ChatProvider tracks unreadChatsCount and totalUnreadMessages cleanly',
      () {
    final chats = ChatProvider(seedWithMockData: true);
    final initialUnreadChats = chats.unreadChatsCount;
    expect(initialUnreadChats, greaterThan(0));
    expect(chats.totalUnreadMessages, greaterThanOrEqualTo(initialUnreadChats));

    for (final c in chats.conversations.toList()) {
      chats.markAsRead(c.id);
    }
    expect(chats.unreadChatsCount, 0);
    expect(chats.totalUnreadMessages, 0);
  });

  test('Swap proposal preserves optional cash top-up and updates completed count',
      () async {
    final chats = ChatProvider(seedWithMockData: false);
    final conv = await chats.startOrOpenSwapChat(
      mockSwapItems.first,
      offeredItem: mockSwapItems[1],
      cashTopUp: '500',
    );
    expect(conv, isNotNull);
    expect(conv!.activeOffer?.cashOffsetText, '+ 500 EGP cash top-up');
    expect(chats.completedSwapsCount, 0);

    await chats.respondToOffer(
      conversation: conv,
      status: SwapOfferStatus.accepted,
    );
    expect(chats.completedSwapsCount, 1);
  });

  testWidgets(
      'ChatRoomScreen Send Swap Offer with cash top-up closes sheet cleanly',
      (tester) async {
    _usePhoneSize(tester);
    final auth = AuthProvider();
    final listings = ListingsProvider(seedWithMockData: true);
    final chats = ChatProvider(seedWithMockData: true);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: listings),
          ChangeNotifierProvider.value(value: chats),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatRoomScreen(
                        conversation: chats.conversations.first,
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Cash top-up (optional)'), '500');
    await tester.pump();

    await tester.tap(find.text('Send Swap Offer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('+ 500 EGP cash top-up'), findsWidgets);

    // Verify withdraw + re-propose keeps target item clean without chaining ⇄
    await tester.tap(find.text('Withdraw').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send Swap Offer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('⇄'), findsNothing);

    // Pending listings are excluded from the swap offer picker until approved
    listings.restoreMyListing(
      MyListing(
        item: mockSwapItems.first.copyWith(title: 'Pending Only Camera'),
        status: ListingStatus.active,
        moderationStatus: 'pending',
        addedAt: DateTime.now(),
      ),
      0,
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('Pending Only Camera'), findsNothing);
  });

  testWidgets('Dark mode toggle switches MaterialApp between light and dark',
      (tester) async {
    _usePhoneSize(tester);
    final settings = SettingsProvider();
    expect(settings.themeMode, ThemeMode.light);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settings.themeMode,
            home: const SettingsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.light,
    );

    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();

    expect(settings.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light);
  });
}
