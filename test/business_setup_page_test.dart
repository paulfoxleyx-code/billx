import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/pages/business_setup_page.dart';
import 'package:billx/features/account/presentation/pages/business_tax_location_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/account/presentation/pages/verify_otp_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onSaveAndContinue,
    String initialBusinessName = 'Ananya Stores',
    String initialOwnerName = 'Ananya Varghese',
    String initialBusinessCategory = 'Stationery & office supplies',
  }) {
    return MaterialApp(
      home: BusinessSetupPage(
        onSaveAndContinue: onSaveAndContinue,
        initialBusinessName: initialBusinessName,
        initialOwnerName: initialOwnerName,
        initialBusinessCategory: initialBusinessCategory,
      ),
    );
  }

  Widget buildTaxLocationTestWidget({
    VoidCallback? onSaveAndContinue,
    String initialCountry = 'India',
    String initialCity = 'Irinjalakuda',
    String initialState = 'Kerala',
    String initialGstin = '32ABCDE1234F1Z5',
  }) {
    return MaterialApp(
      home: BusinessTaxLocationPage(
        initialCountry: initialCountry,
        initialCity: initialCity,
        initialState: initialState,
        initialTaxId: initialGstin,
        onSaveAndContinue: onSaveAndContinue,
      ),
    );
  }

  testWidgets('BusinessSetupPage renders shop details and Continue to Location & Tax on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header & Step 3 badge
    expect(find.text('Business Setup'), findsOneWidget);
    expect(find.text('Let us set up your shop'), findsOneWidget);
    expect(find.text('STEP 3'), findsOneWidget);
    expect(find.text('Business Information'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Field labels
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Owner name'), findsOneWidget);
    expect(find.text('Business category'), findsOneWidget);

    // 3. Field initial values
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Ananya Varghese'), findsOneWidget);
    expect(find.text('Stationery & office supplies'), findsOneWidget);

    // 4. Action button
    expect(find.text('Continue to Location & Tax'), findsOneWidget);
  });

  testWidgets('BusinessSetupPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Business Setup'), findsOneWidget);
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Continue to Location & Tax'), findsOneWidget);
  });

  testWidgets('Editing a form field updates the text field value', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final businessNameFinder = find.widgetWithText(TextField, 'Ananya Stores');
    expect(businessNameFinder, findsOneWidget);

    await tester.enterText(businessNameFinder, 'Ananya Supermarket');
    await tester.pumpAndSettle();

    expect(find.text('Ananya Supermarket'), findsOneWidget);
  });

  testWidgets('Tapping Continue to Location & Tax triggers onSaveAndContinue callback', (WidgetTester tester) async {
    bool saved = false;

    await tester.pumpWidget(
      buildTestWidget(
        onSaveAndContinue: () {
          saved = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue to Location & Tax'));
    await tester.pumpAndSettle();

    expect(saved, isTrue);
  });

  testWidgets('BusinessTaxLocationPage renders Location & Tax elements and handles country switching', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool saved = false;
    await tester.pumpWidget(buildTaxLocationTestWidget(
      onSaveAndContinue: () {
        saved = true;
      },
    ));
    await tester.pumpAndSettle();

    // 1. Header & Step 4 badge
    expect(find.text('Location & Tax Setup'), findsOneWidget);
    expect(find.text('STEP 4 OF 4 • LOCATION & TAX'), findsOneWidget);

    // 2. India default fields
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('India'), findsOneWidget);
    expect(find.text('City'), findsOneWidget);
    expect(find.text('State'), findsOneWidget);
    expect(find.text('GST registration'), findsOneWidget);
    expect(find.text('GSTIN'), findsOneWidget);
    expect(find.text('Irinjalakuda'), findsOneWidget);
    expect(find.text('Kerala'), findsOneWidget);
    expect(find.text('32ABCDE1234F1Z5'), findsOneWidget);

    // 3. Tapping Save & Continue
    expect(find.text('Save & Continue'), findsOneWidget);
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();
    expect(saved, isTrue);
  });

  testWidgets('BusinessTaxLocationPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTaxLocationTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Location & Tax Setup'), findsOneWidget);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Save & Continue'), findsOneWidget);
  });

  testWidgets('VerifyOtpPage default Verify & Continue navigates to SelectBusinessTypePage', (WidgetTester tester) async {
    InjectionContainer.init(isAuthenticated: false);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: VerifyOtpPage(
          initialCode: '123456',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VerifyOtpPage), findsOneWidget);

    // Tap Verify & Continue
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    // SelectBusinessTypePage should now be shown
    expect(find.byType(SelectBusinessTypePage), findsOneWidget);
    expect(find.text('What type of business do you run?'), findsOneWidget);
    expect(find.text('STEP 1 OF 3 • BUSINESS MODEL'), findsOneWidget);
  });

  testWidgets('VerifyOtpPage with nextScreenBuilder navigates directly to BusinessSetupPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: VerifyOtpPage(
          initialCode: '123456',
          nextScreenBuilder: (_) => const BusinessSetupPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VerifyOtpPage), findsOneWidget);

    // Tap Verify & Continue
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    // BusinessSetupPage should now be shown
    expect(find.byType(BusinessSetupPage), findsOneWidget);
    expect(find.text('Business Setup'), findsOneWidget);
    expect(find.text('Let us set up your shop'), findsOneWidget);
    expect(find.text('Business name'), findsOneWidget);
  });

  testWidgets('Business category is non-editable display showing chosen category from Step 1', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      buildTestWidget(
        initialBusinessCategory: 'Mobile, Electronics & Computers',
      ),
    );
    await tester.pumpAndSettle();

    // Verify it displays the selected category and its icon
    expect(find.text('Mobile, Electronics & Computers'), findsOneWidget);
    expect(find.text('📱'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    // Verify it is NOT an editable TextField (only Business name & Owner name are TextFields)
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('BusinessSetupPage automatically displays category saved in AccountBloc from Step 1', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final accountBloc = InjectionContainer.createAccountBloc();
    accountBloc.add(
      const SavePreferencesEvent(
        OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Mobile, Electronics & Computers',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pumpWidget(
      BlocProvider<AccountBloc>.value(
        value: accountBloc,
        child: const MaterialApp(
          home: BusinessSetupPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify BusinessSetupPage automatically retrieved and displayed the category
    expect(find.text('Mobile, Electronics & Computers'), findsOneWidget);
    expect(find.text('📱'), findsOneWidget);
  });

  testWidgets('Pressing enter in Business name moves focus to Owner name, and Enter in Owner name triggers continue', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool didSave = false;
    await tester.pumpWidget(
      buildTestWidget(
        initialBusinessName: 'Super Mart',
        initialOwnerName: 'John Doe',
        onSaveAndContinue: () {
          didSave = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    final textFields = find.byType(TextField);
    expect(textFields, findsNWidgets(2));

    // Submit Enter on Business name (first text field)
    await tester.showKeyboard(textFields.first);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    // Verify Owner name field now has focus
    final ownerFieldFinder = textFields.at(1);
    final ownerTextField = tester.widget<TextField>(ownerFieldFinder);
    expect(ownerTextField.focusNode?.hasFocus, isTrue);

    // Verify Owner name text is selected
    expect(ownerTextField.controller?.selection.isCollapsed, isFalse);
    expect(ownerTextField.controller?.selection.textInside(ownerTextField.controller!.text), 'John Doe');

    // Submit Enter on Owner name (second text field)
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Verify continue was triggered
    expect(didSave, isTrue);
  });

  testWidgets('Validation shows error messages when Business name and Owner name are empty on submit', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool didSave = false;
    await tester.pumpWidget(
      buildTestWidget(
        initialBusinessName: '',
        initialOwnerName: '',
        onSaveAndContinue: () {
          didSave = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Tap Continue to Location & Tax button with empty fields
    await tester.tap(find.text('Continue to Location & Tax'));
    await tester.pumpAndSettle();

    // Verify error messages appear inline
    expect(find.text('Business name is required'), findsOneWidget);
    expect(find.text('Owner name is required'), findsOneWidget);

    // Verify toast / SnackBar does NOT appear
    expect(find.byType(SnackBar), findsNothing);

    // Verify submission did not continue
    expect(didSave, isFalse);
  });

  testWidgets('Validation shows error message when only Owner name is empty', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool didSave = false;
    await tester.pumpWidget(
      buildTestWidget(
        initialBusinessName: 'My Electronics Shop',
        initialOwnerName: '',
        onSaveAndContinue: () {
          didSave = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Tap Continue
    await tester.tap(find.text('Continue to Location & Tax'));
    await tester.pumpAndSettle();

    // Business name has no error, Owner name has error
    expect(find.text('Business name is required'), findsNothing);
    expect(find.text('Owner name is required'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(didSave, isFalse);
  });

  testWidgets('Pressing Enter on empty Business name shows error and prevents moving to Owner name', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      buildTestWidget(
        initialBusinessName: '',
        initialOwnerName: 'Jane Doe',
      ),
    );
    await tester.pumpAndSettle();

    final textFields = find.byType(TextField);
    await tester.showKeyboard(textFields.first);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    // Error should appear for business name
    expect(find.text('Business name is required'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    // Focus should remain on Business name
    final businessTextField = tester.widget<TextField>(textFields.first);
    expect(businessTextField.focusNode?.hasFocus, isTrue);
  });

  testWidgets('BusinessSetupPage fields start empty with placeholder hints for customer input', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: BusinessSetupPage(),
      ),
    );
    await tester.pumpAndSettle();

    final textFields = find.byType(TextField);
    expect(textFields, findsNWidgets(2));

    final businessField = tester.widget<TextField>(textFields.first);
    final ownerField = tester.widget<TextField>(textFields.at(1));

    expect(businessField.controller?.text, isEmpty);
    expect(ownerField.controller?.text, isEmpty);
    expect(find.text('Enter business / store name'), findsOneWidget);
    expect(find.text('Enter owner name'), findsOneWidget);
  });

  testWidgets('BusinessTaxLocationPage defaults to country saved in AccountBloc from Sign In', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final accountBloc = InjectionContainer.createAccountBloc();
    accountBloc.add(
      const SavePreferencesEvent(
        OnboardingPreferences(
          country: 'United Arab Emirates',
          businessCategory: 'Grocery & Supermarket',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pumpWidget(
      BlocProvider<AccountBloc>.value(
        value: accountBloc,
        child: const MaterialApp(
          home: BusinessTaxLocationPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify UAE was selected initially based on Sign In preference
    expect(find.text('United Arab Emirates'), findsOneWidget);
    expect(find.text('Applied Tax Framework: VAT (5% Value Added Tax)'), findsOneWidget);
    expect(find.text('Emirate'), findsOneWidget);
  });

  testWidgets('BusinessTaxLocationPage opens State bottom sheet picker and allows selecting a state with GST code', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      buildTaxLocationTestWidget(
        initialCountry: 'India',
        initialState: 'Kerala',
        initialCity: 'Kochi',
      ),
    );
    await tester.pumpAndSettle();

    // Verify initial state and GST badge
    expect(find.text('State'), findsOneWidget);
    expect(find.text('GST: 32'), findsOneWidget);
    expect(find.text('Kerala'), findsOneWidget);

    // Tap on the State picker box to open bottom sheet
    await tester.tap(find.text('Kerala'));
    await tester.pumpAndSettle();

    // Verify bottom sheet title
    expect(find.text('Select State'), findsOneWidget);

    // Search for Tamil Nadu
    final searchField = find.widgetWithText(TextField, 'Search state...');
    expect(searchField, findsOneWidget);
    await tester.enterText(searchField, 'Tamil');
    await tester.pumpAndSettle();

    expect(find.text('Tamil Nadu'), findsOneWidget);

    // Tap Tamil Nadu (GST: 33)
    await tester.tap(find.text('Tamil Nadu'));
    await tester.pumpAndSettle();

    // State should now be updated to Tamil Nadu with GST: 33
    expect(find.text('Tamil Nadu'), findsOneWidget);
    expect(find.text('GST: 33'), findsOneWidget);

    // GSTIN textfield is NOT auto-set with state GST code
    expect(find.widgetWithText(TextField, '33'), findsNothing);
  });

  testWidgets('BusinessTaxLocationPage allows switching to manual state and city entry', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      buildTaxLocationTestWidget(
        initialCountry: 'India',
        initialState: 'Kerala',
        initialCity: 'Kochi',
      ),
    );
    await tester.pumpAndSettle();

    // Tap the edit icon next to State to switch to manual entry
    final editIcons = find.byIcon(Icons.edit_note);
    expect(editIcons, findsNWidgets(2)); // One for State, one for City

    await tester.tap(editIcons.first);
    await tester.pumpAndSettle();

    // Now a TextField for manual State entry should be visible with a 'List' button
    expect(find.widgetWithText(TextField, 'Kerala'), findsOneWidget);
    expect(find.text('List'), findsOneWidget);

    // Enter a custom state
    await tester.enterText(find.widgetWithText(TextField, 'Kerala'), 'Custom Province');
    await tester.pumpAndSettle();
    expect(find.text('Custom Province'), findsOneWidget);

    expect(find.text('Custom Province'), findsOneWidget);
  });

  testWidgets('Validation requires State and City, preventing Save & Continue if empty', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool didSave = false;
    await tester.pumpWidget(
      buildTaxLocationTestWidget(
        initialCountry: 'India',
        initialState: '',
        initialCity: '',
        initialGstin: '',
        onSaveAndContinue: () {
          didSave = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Tap Save & Continue with empty State and City
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Please select or enter state'), findsOneWidget);
    expect(find.text('Please select or enter city'), findsOneWidget);
    expect(didSave, isFalse);
  });

  testWidgets('Validation requires GSTIN when Registered, preventing Save & Continue if empty', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool didSave = false;
    await tester.pumpWidget(
      buildTaxLocationTestWidget(
        initialCountry: 'India',
        initialState: 'Kerala',
        initialCity: 'Kochi',
        initialGstin: '',
        onSaveAndContinue: () {
          didSave = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Tap Save & Continue with Registered status but empty GSTIN
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter GSTIN for registered business'), findsOneWidget);
    expect(didSave, isFalse);
  });

  testWidgets('Selecting Unregistered deactivates Tax ID field and allows Save & Continue without GSTIN', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool didSave = false;
    await tester.pumpWidget(
      buildTaxLocationTestWidget(
        initialCountry: 'India',
        initialState: 'Kerala',
        initialCity: 'Kochi',
        initialGstin: '',
        onSaveAndContinue: () {
          didSave = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    // Tap Unregistered chip
    await tester.tap(find.text('Unregistered'));
    await tester.pumpAndSettle();

    // Verify Tax ID field is deactivated and shows lock icon
    expect(find.text('Not applicable for unregistered business'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    // Tap Save & Continue
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();

    // Should succeed and invoke onSaveAndContinue
    expect(didSave, isTrue);
  });
}

