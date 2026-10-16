import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/widgets/unsaved_changes_dialog.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/bank_account_page.dart';
import 'package:billx/features/account/presentation/pages/my_contact_details_page.dart';
import 'package:billx/features/account/presentation/pages/my_details_page.dart';
import 'package:billx/features/account/presentation/pages/payment_details_page.dart';
import 'package:billx/features/account/presentation/pages/security_page.dart';
import 'package:billx/features/account/presentation/pages/upi_details_page.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/edit_product_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });
  group('UnsavedChangesDialog', () {
    testWidgets('shows dialog with default texts and handles Keep Editing', (tester) async {
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await UnsavedChangesDialog.show(context);
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      expect(
        find.text('You have unsaved changes. Are you sure you want to discard them and leave?'),
        findsOneWidget,
      );
      expect(find.text('Keep Editing'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);

      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
      expect(find.byType(UnsavedChangesDialog), findsNothing);
    });

    testWidgets('handles Discard action', (tester) async {
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await UnsavedChangesDialog.show(context);
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
      expect(find.byType(UnsavedChangesDialog), findsNothing);
    });
  });

  group('BankAccountPage View vs Edit & Unsaved Changes Flow', () {
    testWidgets('initial view mode disables editing and presents Edit Bank Details button', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: BankAccountPage()));
      await tester.pumpAndSettle();

      // Check initial button is "Edit Bank Details"
      expect(find.text('Edit Bank Details'), findsOneWidget);
      expect(find.text('Save Bank Details'), findsNothing);

      // Verify TextField is readOnly initially
      final holderField = tester.widget<TextField>(find.byType(TextField).first);
      expect(holderField.readOnly, isTrue);

      // Tap "Edit Bank Details" to enter edit mode
      await tester.tap(find.text('Edit Bank Details'));
      await tester.pumpAndSettle();

      // Now "Save Bank Details" is displayed, but disabled because no changes yet
      expect(find.text('Save Bank Details'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      final saveButton = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Bank Details'));
      expect(saveButton.onPressed, isNull);

      // Enter text into Account holder
      await tester.enterText(find.byType(TextField).first, 'John Doe Business');
      await tester.pumpAndSettle();

      // Save button should now be enabled
      final enabledSaveButton = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Bank Details'));
      expect(enabledSaveButton.onPressed, isNotNull);

      // Tapping Cancel with unsaved changes shows confirmation dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Discard unsaved changes?'), findsOneWidget);

      // Keep editing keeps the dialog closed and retains entered text
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();
      expect(find.text('John Doe Business'), findsOneWidget);

      // Tapping Cancel and confirming Discard reverts to initial state and exits edit mode
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Bank Details'), findsOneWidget);
    });
  });

  group('UpiDetailsPage View vs Edit & Unsaved Changes Flow', () {
    testWidgets('initial view mode and transition into edit mode', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: UpiDetailsPage()));
      await tester.pumpAndSettle();

      expect(find.text('Edit UPI Details'), findsOneWidget);
      expect(find.text('Save UPI Details'), findsNothing);

      final upiField = tester.widget<TextField>(find.byType(TextField).first);
      expect(upiField.readOnly, isTrue);

      // Enter edit mode
      await tester.tap(find.text('Edit UPI Details'));
      await tester.pumpAndSettle();

      expect(find.text('Save UPI Details'), findsOneWidget);
      final saveButton = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save UPI Details'));
      expect(saveButton.onPressed, isNull);

      // Modify UPI ID
      await tester.enterText(find.byType(TextField).first, 'store@upi');
      await tester.pumpAndSettle();

      final enabledSaveButton = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save UPI Details'));
      expect(enabledSaveButton.onPressed, isNotNull);
    });
  });

  group('EditProductPage Save Flow', () {
    testWidgets('Save Product should save and pop without showing UnsavedChangesDialog', (tester) async {
      const sampleProduct = ProductItem(
        id: 'prod_1',
        name: 'A4 Copier Paper',
        price: 400.0,
        unit: 'pack',
        stockQuantity: 42,
        category: 'Paper',
        gstRate: 18.0,
      );

      final productsBloc = InjectionContainer.createProductsBloc();
      await tester.pumpWidget(
        BlocProvider<ProductsBloc>.value(
          value: productsBloc,
          child: const MaterialApp(
            home: EditProductPage(product: sampleProduct),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter text into product name
      final nameFinder = find.widgetWithText(TextField, 'A4 Copier Paper');
      await tester.enterText(nameFinder, 'A4 Deluxe Paper');
      await tester.pumpAndSettle();

      // Tap Save Product
      await tester.tap(find.text('Save Product'));
      await tester.pumpAndSettle();

      // UnsavedChangesDialog SHOULD NOT APPEAR!
      expect(find.byType(UnsavedChangesDialog), findsNothing);
    });

    testWidgets('MyDetailsPage Save Changes should not trigger UnsavedChangesDialog', (tester) async {
      const sampleProfile = UserProfile(
        id: 'user_1',
        name: 'Paul Fox',
        storeName: 'Acme Stationery',
        initials: 'PF',
        phoneNumber: '+91 98765 43210',
        email: 'paul@example.com',
        gstin: '32ABCDE1234F1Z5',
        address: '123 Market St',
        upiId: 'paul@upi',
      );

      final accountBloc = InjectionContainer.createAccountBloc();
      await tester.pumpWidget(
        BlocProvider<AccountBloc>.value(
          value: accountBloc,
          child: const MaterialApp(
            home: MyDetailsPage(profile: sampleProfile),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Edit Details
      await tester.tap(find.text('Edit Details'));
      await tester.pumpAndSettle();

      // Enter new store name
      final nameFinder = find.widgetWithText(TextField, 'Acme Stationery').first;
      await tester.enterText(nameFinder, 'Acme Mega Store');
      await tester.pumpAndSettle();

      // Tap Save Changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // Check if UnsavedChangesDialog appeared!
      expect(find.byType(UnsavedChangesDialog), findsNothing);
    });

    testWidgets('PaymentDetailsPage Save Preferences is disabled until an option is changed', (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: PaymentDetailsPage()));
      await tester.pumpAndSettle();

      // Initially Save Preferences must be disabled
      final initialBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Preferences'));
      expect(initialBtn.onPressed, isNull);

      // Tap Card switch (last switch) to enable it
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();

      // Now button must be enabled
      final enabledBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Preferences'));
      expect(enabledBtn.onPressed, isNotNull);

      // Revert Card switch back
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();

      // Button should be disabled again
      final revertedBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Preferences'));
      expect(revertedBtn.onPressed, isNull);

      // Change switch again and tap Save Preferences
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Preferences'));
      await tester.pumpAndSettle();

      // Verify success snackbar and button disabled again
      expect(find.text('Payment preferences saved'), findsOneWidget);
      final savedBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Preferences'));
      expect(savedBtn.onPressed, isNull);
      expect(find.byType(UnsavedChangesDialog), findsNothing);
    });

    testWidgets('SecurityPage Save Settings is disabled until an option is changed', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SecurityPage()));
      await tester.pumpAndSettle();

      // Initially Save Settings must be disabled
      final initialBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Settings'));
      expect(initialBtn.onPressed, isNull);

      // Tap App lock switch
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      // Now button must be enabled
      final enabledBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Settings'));
      expect(enabledBtn.onPressed, isNotNull);

      // Tap Save Settings
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Settings'));
      await tester.pumpAndSettle();

      // Verify success snackbar and button disabled again
      expect(find.text('Security settings saved'), findsOneWidget);
      final savedBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Settings'));
      expect(savedBtn.onPressed, isNull);
      expect(find.byType(UnsavedChangesDialog), findsNothing);
    });

    testWidgets('MyContactDetailsPage View vs Edit & Save Changes Flow', (tester) async {
      const profile = UserProfile(
        id: 'user_1',
        name: 'Ananya Sharma',
        storeName: 'Ananya Stores',
        initials: 'AS',
        phoneNumber: '+91 98765 43210',
        email: 'ananya@billx.io',
        gstin: '32AAAAA0000A1Z5',
        address: 'Shop 4, Main Road, Irinjalakuda, Kerala - 680121',
        upiId: 'ananya@upi',
      );
      await tester.pumpWidget(
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
          child: MaterialApp(home: MyContactDetailsPage(profile: profile)),
        ),
      );
      await tester.pumpAndSettle();

      // Initially in View mode: "Edit Contact Details" button is shown
      expect(find.text('Edit Contact Details'), findsOneWidget);
      expect(find.text('Save Changes'), findsNothing);

      // Tap "Edit Contact Details"
      await tester.tap(find.text('Edit Contact Details'));
      await tester.pumpAndSettle();

      // In Edit Mode: "Cancel" and disabled "Save Changes"
      expect(find.text('Cancel'), findsOneWidget);
      final saveBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Changes'));
      expect(saveBtn.onPressed, isNull);

      // Make a change to mobile number
      await tester.enterText(find.byType(TextField).first, '+91 99999 88888');
      await tester.pumpAndSettle();

      // Now "Save Changes" must be enabled
      final enabledSaveBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Changes'));
      expect(enabledSaveBtn.onPressed, isNotNull);

      // Tap "Save Changes"
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
      await tester.pumpAndSettle();

      // Success snackbar and returned to view mode
      expect(find.text('Contact details updated successfully'), findsOneWidget);
      expect(find.text('Edit Contact Details'), findsOneWidget);
      expect(find.byType(UnsavedChangesDialog), findsNothing);
    });
  });
}
