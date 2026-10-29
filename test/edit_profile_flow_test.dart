import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/edit_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  const testProfile = UserProfile(
    id: 'user_1',
    name: 'Ananya Sharma',
    storeName: 'Ananya Stores',
    initials: 'AS',
    phoneNumber: '+91 98765 43210',
    email: 'ananya@billx.app',
    gstin: '29ABCDE1234F1Z5',
    address: '123 Market St',
    upiId: 'ananya@upi',
  );

  testWidgets(
    'EditProfilePage view mode vs edit mode flow: Edit Details enables fields, Save Changes saves and disables editing',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
          child: const MaterialApp(
            home: EditProfilePage(profile: testProfile),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initially in view mode: "Edit Details" button is shown
      expect(find.text('Edit Details'), findsOneWidget);
      expect(find.text('Save Changes'), findsNothing);
      expect(find.text('Cancel'), findsNothing);

      // Verify fields are read-only
      final ownerField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Ananya Sharma'),
      );
      expect(ownerField.readOnly, isTrue);

      // 2. Tap "Edit Details" to enable editing
      await tester.tap(find.text('Edit Details'));
      await tester.pumpAndSettle();

      // Fields are now editable
      final ownerFieldEditing = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Ananya Sharma'),
      );
      expect(ownerFieldEditing.readOnly, isFalse);

      // Bottom bar shows Cancel and Save Changes
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);

      // 3. Edit name
      await tester.enterText(
        find.widgetWithText(TextField, 'Ananya Sharma'),
        'Ananya Kumar',
      );
      await tester.pumpAndSettle();

      // 4. Tap "Save Changes"
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      // SnackBar confirmation is shown
      expect(find.text('Profile saved successfully'), findsOneWidget);

      // 5. Returns to view mode ("dont want to be able to edit")
      expect(find.text('Edit Details'), findsOneWidget);
      expect(find.text('Save Changes'), findsNothing);

      final ownerFieldAfterSave = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Ananya Kumar'),
      );
      expect(ownerFieldAfterSave.readOnly, isTrue);
    },
  );
}

