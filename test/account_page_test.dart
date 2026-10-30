import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/pages/edit_profile_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  testWidgets('AccountPage renders properly on Mobile (390 x 844) and navigates back', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap the 'AV' avatar on Dashboard header to navigate to Account
    final avatarFinder = find.text('AV');
    expect(avatarFinder, findsAtLeast(1));
    await tester.tap(avatarFinder.first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 1. Header assertions
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Your business, your way'), findsOneWidget);

    // 2. Profile hero figures
    expect(find.text('Ananya Varghese'), findsOneWidget);
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Edit profile'), findsOneWidget);

    // 3. Settings menu items
    expect(find.text('Business Details'), findsOneWidget);
    expect(find.text('Payment Details'), findsOneWidget);
    expect(find.text('Quote Generation'), findsOneWidget);
    expect(find.text('My Logo'), findsOneWidget);
    expect(find.text('App Settings'), findsOneWidget);

    // 4. Log out tile
    expect(find.text('Log out'), findsOneWidget);

    // 5. Footer branding
    expect(find.text('SM BillX'), findsOneWidget);
    expect(find.text('A product of Salesmarker.in · v1.0.0'), findsOneWidget);

    // 6. Test Back button navigation
    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Should return to Dashboard
    expect(find.text('Account'), findsNothing);
    expect(find.text('New Sale'), findsOneWidget);
  });

  testWidgets('Tapping Edit profile opens bottom sheet and updates profile', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(
          home: AccountPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify initial name
    expect(find.text('Ananya Varghese'), findsOneWidget);

    // Tap 'Edit profile'
    await tester.tap(find.text('Edit profile'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Edit Profile page should be visible
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Edit Details'), findsOneWidget);

    // Tap 'Edit Details' to enter editing mode
    await tester.tap(find.text('Edit Details'));
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);

    // Return to Account
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile'), findsNothing);
  });

  testWidgets('AccountPage renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(
          home: AccountPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify Tablet layout elements
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Ananya Varghese'), findsOneWidget);
    expect(find.text('Business Details'), findsOneWidget);
    expect(find.text('SM BillX'), findsOneWidget);
  });

  testWidgets('Business Details opens business, tax, address and contact information form', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Business Details'));
    await tester.pumpAndSettle();

    expect(find.text('Business Details'), findsOneWidget);
    expect(find.text('Business, tax & store contact information'), findsOneWidget);
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Legal business name'), findsNothing);
    expect(find.text('Domain'), findsOneWidget);
    expect(find.text('Company mail'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Add additional phone number'), findsOneWidget);
    expect(find.text('Business type'), findsOneWidget);
    expect(find.text('Business category'), findsOneWidget);
    expect(find.text('Shop location'), findsOneWidget);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('India'), findsWidgets);
    expect(find.text('Applied Tax Framework: GST (Goods & Services Tax)'), findsOneWidget);
    expect(find.text('City'), findsOneWidget);
    expect(find.text('State'), findsOneWidget);
    expect(find.text('Street address'), findsOneWidget);
    expect(find.text('PIN / Postal code'), findsOneWidget);
    expect(find.text('Tax details'), findsOneWidget);
    expect(find.text('Invoice display preferences'), findsOneWidget);
    expect(find.text('GST registration'), findsOneWidget);
    expect(find.text('Registered'), findsOneWidget);
    expect(find.text('Composition'), findsOneWidget);
    expect(find.text('Unregistered'), findsOneWidget);
    expect(find.text('GSTIN'), findsOneWidget);
    expect(find.text('Goods and Services Tax Identification Number'), findsOneWidget);
    expect(find.text('Edit Details'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('Payment Details opens payment preferences form', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Payment Details'));
    await tester.pumpAndSettle();

    expect(find.text('Payment Details'), findsOneWidget);
    expect(find.text('Let clients pay you easily'), findsOneWidget);
    expect(find.text('Payment methods'), findsOneWidget);
    expect(find.text('HDFC Bank · ending 4821'), findsOneWidget);
    expect(find.text('ananyastores@upi'), findsOneWidget);
    expect(find.text('Accepted payments'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    expect(find.text('Bank transfer'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Card'), findsOneWidget);
    expect(find.text('Save Preferences'), findsNothing);

    await tester.tap(find.text('Bank account'));
    await tester.pumpAndSettle();

    expect(find.text('Bank Account'), findsOneWidget);
    expect(find.text('Shown on shared invoices'), findsOneWidget);
    expect(find.text('Account holder'), findsOneWidget);
    expect(find.text('Bank name'), findsOneWidget);
    expect(find.text('Confirm account number'), findsOneWidget);
    expect(find.text('Enter bank IFSC'), findsOneWidget);
    expect(find.text('Branch'), findsOneWidget);
    expect(find.text('Account type'), findsOneWidget);
    expect(find.text('Edit Bank Details'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('UPI details'));
    await tester.pumpAndSettle();

    expect(find.text('UPI Details'), findsOneWidget);
    expect(find.text('Your business payment address'), findsOneWidget);
    expect(find.text('UPI ID'), findsOneWidget);
    expect(find.text('Display name'), findsOneWidget);
    expect(find.text('Add your UPI QR'), findsOneWidget);
    expect(find.text('Choose QR image'), findsOneWidget);
    expect(find.text('Show UPI ID on invoices'), findsOneWidget);
    expect(find.text('Edit UPI Details'), findsOneWidget);
  });

  testWidgets('Quote Generation opens searchable quote catalogue', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Quote Generation'));
    await tester.pumpAndSettle();

    expect(find.text('Quote Generation'), findsOneWidget);
    expect(find.text('Create, share & convert quotations'), findsOneWidget);
    expect(find.text('₹28,650'), findsOneWidget);
    expect(find.text('Open quote value · 3 quotations'), findsOneWidget);
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('Meera Stores'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('New Quote'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'City');
    await tester.pumpAndSettle();
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('Kavya Traders'), findsNothing);

    await tester.tap(find.text('New Quote'));
    await tester.pumpAndSettle();

    expect(find.text('Create Quote'), findsOneWidget);
    expect(find.text('QT-2026-014 · Draft'), findsOneWidget);
    expect(find.text('Quote to'), findsOneWidget);
    expect(find.text('Select or enter client name'), findsOneWidget);
    expect(find.text('Valid until'), findsOneWidget);
    expect(find.text('24 Sep 2026'), findsOneWidget);
    expect(find.text('Quoted items'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('Ballpoint Pens'), findsOneWidget);
    expect(find.text('Add item'), findsOneWidget);
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('GST · 18%'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Save Quote'), findsOneWidget);

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.text('Quote Preview'), findsOneWidget);
    expect(find.text('QT-2026-014'), findsOneWidget);
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('GSTIN: 32ABCDE1234F1Z5'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('QUOTATION'), findsOneWidget);
    expect(find.text('Prepared for Kavya Traders'), findsOneWidget);
    expect(find.text('17 Sep 2026 · Valid until 24 Sep 2026'), findsOneWidget);
    expect(find.text('₹3,540'), findsOneWidget);
    expect(find.text('Share Quote'), findsOneWidget);
    expect(find.text('Create Bill'), findsOneWidget);
  });

  testWidgets('My Logo opens logo settings page', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Logo'));
    await tester.pumpAndSettle();

    expect(find.text('My Logo'), findsOneWidget);
    expect(find.text('Your brand on every bill'), findsOneWidget);
    expect(find.text('AS'), findsOneWidget);
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Current logo'), findsOneWidget);
    expect(find.text('Upload new logo'), findsOneWidget);
    expect(find.text('Preview on invoice'), findsOneWidget);
    expect(find.text('Remove logo'), findsOneWidget);
    expect(find.text('Logo guidelines'), findsOneWidget);
    expect(find.text('Where should your logo appear?'), findsOneWidget);
    expect(find.text('Both Formats'), findsOneWidget);
    expect(find.text('Show on invoices'), findsNothing);
    expect(find.text('Show on thermal receipts'), findsNothing);
    expect(find.text('Save Logo'), findsOneWidget);

    await tester.tap(find.text('Preview on invoice'));
    await tester.pumpAndSettle();

    expect(find.text('Logo Preview'), findsOneWidget);
    expect(find.text('Invoice branding preview'), findsOneWidget);
    expect(find.text('TAX INVOICE'), findsOneWidget);
    expect(find.text('INV-2026-048 · 17 Sep 2026'), findsOneWidget);
    expect(find.text('Bill to · Kavya Traders'), findsOneWidget);
    expect(find.text('Invoice total'), findsOneWidget);
    expect(find.text('This preview shows how your logo and business name\nappear on a shared document.'), findsOneWidget);
    expect(find.text('Back to Logo'), findsOneWidget);
    expect(find.text('Save Logo'), findsOneWidget);
  });

  testWidgets('App Settings opens settings catalogue', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('App Settings'));
    await tester.pumpAndSettle();

    expect(find.text('App Settings'), findsOneWidget);
    expect(find.text('Make SM BillX work your way'), findsOneWidget);
    expect(find.text('Billing preferences'), findsOneWidget);
    expect(find.text('Invoice settings'), findsOneWidget);
    expect(find.text('Numbering, taxes and payment terms'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Due reminders and payment updates'), findsOneWidget);
    expect(find.text('Language & region'), findsOneWidget);
    expect(find.text('English · India · INR'), findsOneWidget);
    expect(find.text('Account & data'), findsOneWidget);
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Backup & export'), findsOneWidget);
    expect(find.text('Help & support'), findsOneWidget);

    await tester.ensureVisible(find.text('Security'));
    await tester.tap(find.text('Security'));
    await tester.pumpAndSettle();

    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Protect access to your business'), findsOneWidget);
    expect(find.text('App lock'), findsOneWidget);
    expect(find.text('Ask for a PIN when the app opens'), findsOneWidget);
    expect(find.text('Use biometrics'), findsOneWidget);
    expect(find.text('Use the device fingerprint or face unlock'), findsOneWidget);
    expect(find.text('Change app PIN'), findsOneWidget);
    expect(find.text('Set a new 4-digit code'), findsOneWidget);
    expect(find.text('Auto-lock'), findsOneWidget);
    expect(find.text('After 2 minutes'), findsOneWidget);
    expect(find.text('Signed-in devices'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    expect(find.text('Android · Last active now'), findsOneWidget);
    expect(find.text('Current'), findsOneWidget);
    expect(find.text('Web session'), findsOneWidget);
    expect(find.text('Chrome · Last active 16 Sep'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Save Settings'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Backup & export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Backup & export'));
    await tester.pumpAndSettle();

    expect(find.text('Backup & Export'), findsOneWidget);
    expect(find.text('Keep your records available'), findsOneWidget);
    expect(find.text('Up to date'), findsOneWidget);
    expect(find.text('Last synced just now'), findsOneWidget);
    expect(find.text('17 Sep 2026 · 12:10 PM'), findsOneWidget);
    expect(find.text('Automatic sync'), findsOneWidget);
    expect(find.text('Sync changes when internet is available'), findsOneWidget);
    expect(find.text('Wi‑Fi only'), findsOneWidget);
    expect(find.text('Use Wi‑Fi for document attachments'), findsOneWidget);
    expect(find.text('Your business data'), findsOneWidget);
    expect(find.text('Invoices'), findsOneWidget);
    expect(find.text('42 saved invoices'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('24 catalogue items'), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('18 client records'), findsOneWidget);
    expect(find.text('Export Data'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Invoice settings'));
    await tester.tap(find.text('Invoice settings'));
    await tester.pumpAndSettle();

    expect(find.text('Invoice Settings'), findsOneWidget);
    expect(find.text('Defaults for new invoices'), findsOneWidget);
    expect(find.text('Invoice numbering'), findsOneWidget);
    expect(find.text('Invoice prefix'), findsOneWidget);
    expect(find.text('e.g. INV-2026-'), findsOneWidget);
    expect(find.text('Next invoice number'), findsOneWidget);
    expect(find.text('Order number'), findsOneWidget);
    expect(find.text('Billed to'), findsOneWidget);
    expect(find.text('Client name'), findsOneWidget);
    expect(find.text('Tax & payment'), findsOneWidget);
    expect(find.text('Default price entry'), findsOneWidget);
    expect(find.text('e.g. Exclusive of GST'), findsOneWidget);
    expect(find.text('Default GST rate'), findsOneWidget);
    expect(find.text('Payment terms'), findsOneWidget);
    expect(find.text('Round off total'), findsOneWidget);
    expect(find.text('Edit Invoice Settings'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Notifications'));
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Choose which updates you receive'), findsOneWidget);
    expect(find.text('Payment updates'), findsOneWidget);
    expect(find.text('Payment received'), findsOneWidget);
    expect(find.text('Upcoming dues'), findsOneWidget);
    expect(find.text('Overdue invoices'), findsOneWidget);
    expect(find.text('Reminder timing'), findsOneWidget);
    expect(find.text('e.g. 1 day before the due date'), findsOneWidget);
    expect(find.text('Business & in-app alerts'), findsOneWidget);
    expect(find.text('Low stock alerts'), findsOneWidget);
    expect(find.text('Daily sales summary'), findsOneWidget);
    expect(find.text('Save Preferences'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Language & region'));
    await tester.tap(find.text('Language & region'));
    await tester.pumpAndSettle();

    expect(find.text('Language & Region'), findsOneWidget);
    expect(find.text('Local formats for your business'), findsOneWidget);
    expect(find.text('Display language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Current language'), findsOneWidget);
    expect(find.text('Selected'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('Hindi'), findsOneWidget);
    expect(find.text('മലയാളം'), findsOneWidget);
    expect(find.text('Malayalam'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    expect(find.text('Tamil'), findsOneWidget);
    expect(find.text('Regional formats'), findsOneWidget);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('e.g. India, United States'), findsOneWidget);
    expect(find.text('Currency'), findsOneWidget);
    expect(find.text('Save Preferences'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Help & support'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help & support'));
    await tester.pumpAndSettle();

    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('We are here to help'), findsOneWidget);
    expect(find.text('How can we help?'), findsOneWidget);
    expect(find.text('Search help'), findsOneWidget);
    expect(find.text('Try "record a payment"'), findsOneWidget);
    expect(find.text('Create your first invoice'), findsOneWidget);
    expect(find.text('A guide to parties, products and taxes'), findsOneWidget);
    expect(find.text('Track pending payments'), findsOneWidget);
    expect(find.text('Record full or partial receipts'), findsOneWidget);
    expect(find.text('Manage your catalogue'), findsOneWidget);
    expect(find.text('Add products and update stock'), findsOneWidget);
    expect(find.text('Contact support'), findsOneWidget);
    expect(find.text('Send a support request'), findsOneWidget);
    expect(find.text('App information'), findsOneWidget);
    expect(find.text('SM BillX · Version 1.0.0'), findsOneWidget);
    expect(find.text('A product of Salesmarker.in'), findsOneWidget);
  });

  testWidgets('Invoice layout opens customize design as a second screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('App Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invoice settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Invoice layout'));
    await tester.tap(find.text('Invoice layout'));
    await tester.pumpAndSettle();

    expect(find.text('Invoice Layout'), findsOneWidget);
    expect(find.text('Select default PDF design'), findsOneWidget);
    expect(find.text('Classic (Recommended)'), findsOneWidget);
    expect(find.text('Compact'), findsOneWidget);
    expect(find.text('Modern Branded'), findsOneWidget);
    expect(find.text('Customize Layout'), findsOneWidget);

    await tester.tap(find.text('Customize Layout'));
    await tester.pumpAndSettle();

    expect(find.text('Customize Design'), findsOneWidget);
    expect(find.text('Set preferences for INV-2026'), findsOneWidget);
    expect(find.text('Template Name'), findsOneWidget);
    expect(find.text('Show Business Logo'), findsOneWidget);
    expect(find.text('Show Signature Line'), findsOneWidget);
    expect(find.text('Branding Placement'), findsOneWidget);
    expect(find.text('Left Aligned'), findsOneWidget);
    expect(find.text('Right Aligned'), findsOneWidget);
    expect(find.text('Business Details to Include'), findsOneWidget);
    expect(find.text('Show GSTIN (32ABCDE1234F1Z5)'), findsOneWidget);
    expect(find.text('Save Layout'), findsOneWidget);
  });

  testWidgets('AccountPage AppBar does not show profile editing action', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify AppBar has Account title and no Edit Profile action
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Your business, your way'), findsOneWidget);

    final editActionFinder = find.byKey(const Key('appbar_edit_profile_action'));
    expect(editActionFinder, findsNothing);
  });

  testWidgets('EditProfilePage allows editing Role option when Edit Details is pressed', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final accountBloc = InjectionContainer.createAccountBloc();
    const testProfile = UserProfile(
      id: 'test_user',
      name: 'Ananya Varghese',
      storeName: 'Ananya Stores',
      initials: 'AV',
      phoneNumber: '+91 98765 43210',
      email: 'ananya@stores.com',
      gstin: '32ABCDE1234F1Z5',
      address: 'Kochi, Kerala',
      upiId: 'ananya@upi',
      role: 'Store Manager',
    );

    await tester.pumpWidget(
      BlocProvider<AccountBloc>.value(
        value: accountBloc,
        child: const MaterialApp(
          home: EditProfilePage(profile: testProfile),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify initial role is displayed
    expect(find.widgetWithText(TextField, 'Store Manager'), findsOneWidget);

    // CommonAppBar on EditProfilePage should NOT show the avatar button
    expect(find.byTooltip('Account'), findsNothing);

    // Tap Edit Details
    await tester.tap(find.text('Edit Details'));
    await tester.pumpAndSettle();

    // Role text field should now be editable
    final roleField = find.widgetWithText(TextField, 'Store Manager');
    expect(roleField, findsOneWidget);
    await tester.enterText(roleField, 'Founder & Managing Director');
    await tester.pumpAndSettle();

    expect(find.text('Founder & Managing Director'), findsOneWidget);

    // Save changes
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Profile saved successfully'), findsOneWidget);
  });
}
