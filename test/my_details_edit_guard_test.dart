import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/my_details_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  const sampleProfile = UserProfile(
    id: 'user_1',
    name: 'Paul Fox',
    storeName: 'Acme Stationery',
    initials: 'PF',
    phoneNumber: '+91 98765 43210',
    email: 'paul@example.com',
    gstin: '32ABCDE1234F1Z5',
    address: '123 Market St, 680121',
    upiId: 'paul@upi',
  );

  Widget createSubject({UserProfile profile = sampleProfile}) {
    return BlocProvider<AccountBloc>(
      create: (_) => InjectionContainer.createAccountBloc(),
      child: MaterialApp(
        home: MyDetailsPage(
          profile: profile,
          preferences: const OnboardingPreferences(
            country: 'India',
            state: 'Assam',
            city: 'Dibrugarh',
            printAddressOnInvoice: true,
            printPhoneOnInvoice: true,
            printEmailOnInvoice: true,
          ),
        ),
      ),
    );
  }

  group('MyDetailsPage Edit Guard & Cancel/Save Flow', () {
    testWidgets('View mode strictly disables inputs, switches, and additional phone button', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      // Bottom button is "Edit Details"
      expect(find.text('Edit Details'), findsOneWidget);
      expect(find.text('Save Changes'), findsNothing);
      expect(find.text('Cancel'), findsNothing);

      // Verify business name is readOnly and cannot request focus
      final nameFinder = find.widgetWithText(TextField, 'Acme Stationery').first;
      final nameField = tester.widget<TextField>(nameFinder);
      expect(nameField.readOnly, isTrue);
      expect(nameField.canRequestFocus, isFalse);

      // Tapping on text field in view mode does not gain focus or show border
      await tester.tap(nameFinder);
      await tester.pumpAndSettle();
      expect(nameField.focusNode?.hasFocus ?? false, isFalse);

      // Verify "Add additional phone number" tap does not add fields and does not enter edit mode
      final addPhoneFinder = find.text('Add additional phone number');
      expect(addPhoneFinder, findsOneWidget);
      await tester.tap(addPhoneFinder);
      await tester.pumpAndSettle();

      // Should STILL be in view mode ("Edit Details")
      expect(find.text('Edit Details'), findsOneWidget);
      expect(find.text('Additional phone 1'), findsNothing);

      // Verify switches cannot be toggled in view mode
      final switchWidget = tester.widget<Switch>(find.byType(Switch).first);
      expect(switchWidget.onChanged, isNull);
    });

    testWidgets('Cancel without changes transitions directly back to Edit Details', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      // Enter edit mode
      await tester.tap(find.text('Edit Details'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);

      // Tap Cancel without changes
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Directly returns to Edit Details without any dialog
      expect(find.text('Edit Details'), findsOneWidget);
      expect(find.text('Discard or Save Changes?'), findsNothing);
    });

    testWidgets('Cancel with changes shows Discard or Save dialog; Save option saves and exits', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      // Enter edit mode
      await tester.tap(find.text('Edit Details'));
      await tester.pumpAndSettle();

      // Edit business name
      final nameFinder = find.widgetWithText(TextField, 'Acme Stationery').first;
      await tester.enterText(nameFinder, 'Acme Super Store');
      await tester.pumpAndSettle();

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Confirmation dialog appears with Discard and Save
      expect(find.text('Discard or Save Changes?'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Discard'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Save'), findsOneWidget);

      // Tap Save in the dialog
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
      await tester.pumpAndSettle();

      // Dialog closed, changes saved, and back to Edit Details
      expect(find.text('Discard or Save Changes?'), findsNothing);
      expect(find.text('Edit Details'), findsOneWidget);
      expect(find.text('Details saved successfully'), findsOneWidget);
      expect(find.text('Acme Super Store'), findsOneWidget);
    });

    testWidgets('Cancel with changes shows Discard or Save dialog; Discard option reverts and exits', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      // Enter edit mode
      await tester.tap(find.text('Edit Details'));
      await tester.pumpAndSettle();

      // Edit business name
      final nameFinder = find.widgetWithText(TextField, 'Acme Stationery').first;
      await tester.enterText(nameFinder, 'Acme Super Store');
      await tester.pumpAndSettle();

      // Add additional phone number
      await tester.tap(find.text('Add additional phone number'));
      await tester.pumpAndSettle();
      expect(find.text('Additional phone 1'), findsOneWidget);

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Confirmation dialog appears
      expect(find.text('Discard or Save Changes?'), findsOneWidget);

      // Tap Discard in the dialog
      await tester.tap(find.widgetWithText(OutlinedButton, 'Discard'));
      await tester.pumpAndSettle();

      // Dialog closed, changes reverted, and back to Edit Details
      expect(find.text('Discard or Save Changes?'), findsNothing);
      expect(find.text('Edit Details'), findsOneWidget);
      expect(find.text('Acme Stationery'), findsOneWidget);
      expect(find.text('Additional phone 1'), findsNothing);
    });
  });
}

