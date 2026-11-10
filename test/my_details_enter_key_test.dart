import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/my_details_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  const sampleProfile = UserProfile(
    id: 'user_1',
    name: 'Paul Alex',
    storeName: 'Aiden Supermarket',
    initials: 'PA',
    phoneNumber: '+91 98765 43210',
    email: 'contact@aidensupermarket.com',
    gstin: '32ABCDE1234F1Z5',
    address: 'Irinjalakuda, Kerala, India',
    upiId: 'aiden@upi',
    domain: 'www.aidensupermarket.com',
  );

  Widget createWidgetUnderTest() {
    return BlocProvider<AccountBloc>.value(
      value: InjectionContainer.createAccountBloc(),
      child: const MaterialApp(
        home: MyDetailsPage(profile: sampleProfile),
      ),
    );
  }

  testWidgets('MyDetailsPage does not have "Business identity" heading and renders Domain, Company mail, Mobile number', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify "Business identity" is removed
    expect(find.text('Business identity'), findsNothing);

    // Verify business information fields exist
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Legal business name'), findsNothing);
    expect(find.text('Domain'), findsOneWidget);
    expect(find.text('Company mail'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Add additional phone number'), findsOneWidget);
    expect(find.text('Business type'), findsOneWidget);
    expect(find.text('Business category'), findsOneWidget);
  });

  testWidgets('MyDetailsPage navigates through all fields with Enter and saves on last field', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap Edit Details to begin
    await tester.tap(find.text('Edit Details'));
    await tester.pumpAndSettle();

    // 1. Business name should be focused initially
    final businessNameFinder = find.widgetWithText(TextField, 'Aiden Supermarket').first;
    expect(tester.widget<TextField>(businessNameFinder).focusNode?.hasFocus, isTrue);

    // Press Enter -> moves directly to Domain
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final domainFinder = find.widgetWithText(TextField, 'www.aidensupermarket.com');
    expect(tester.widget<TextField>(domainFinder).focusNode?.hasFocus, isTrue);

    // Press Enter -> moves to Company mail
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final emailFinder = find.widgetWithText(TextField, 'contact@aidensupermarket.com');
    expect(tester.widget<TextField>(emailFinder).focusNode?.hasFocus, isTrue);

    // Press Enter -> moves to Mobile number
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final phoneFinder = find.widgetWithText(TextField, '+91 98765 43210');
    expect(tester.widget<TextField>(phoneFinder).focusNode?.hasFocus, isTrue);

    // Press Enter -> moves to Street address
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final streetFinder = find.widgetWithText(TextField, 'Irinjalakuda');
    expect(tester.widget<TextField>(streetFinder).focusNode?.hasFocus, isTrue);

    // Press Enter -> moves to PIN code
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final pinFinder = find.widgetWithText(TextField, '');
    expect(tester.widget<TextField>(pinFinder.last).focusNode?.hasFocus, isTrue);

    // Press Enter -> moves to Tax ID / GSTIN
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final taxIdFinder = find.widgetWithText(TextField, '32ABCDE1234F1Z5');
    expect(tester.widget<TextField>(taxIdFinder).focusNode?.hasFocus, isTrue);

    // Press Enter (Done action) on Tax ID -> Saves changes and exits edit mode
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Verify saved snackbar and edit button reappears
    expect(find.text('Details saved successfully'), findsOneWidget);
    expect(find.text('Edit Details'), findsOneWidget);
  });

  testWidgets('Ctrl + Enter saves changes immediately from any field', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap Edit Details
    await tester.tap(find.text('Edit Details'));
    await tester.pumpAndSettle();

    // Modify Domain
    final domainFinder = find.widgetWithText(TextField, 'www.aidensupermarket.com');
    await tester.enterText(domainFinder, 'www.mynewdomain.com');
    await tester.pumpAndSettle();

    // Trigger Ctrl + Enter
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    // Verify saved
    expect(find.text('Details saved successfully'), findsOneWidget);
    expect(find.text('Edit Details'), findsOneWidget);
  });

  testWidgets('MyDetailsPage adding and removing additional phone number', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap "Edit Details" to enter edit mode first
    await tester.tap(find.text('Edit Details'));
    await tester.pumpAndSettle();

    // Tap "Add additional phone number"
    final addPhoneBtn = find.text('Add additional phone number');
    expect(addPhoneBtn, findsOneWidget);
    await tester.tap(addPhoneBtn);
    await tester.pumpAndSettle();

    // Verify additional phone field is present
    expect(find.text('Additional phone 1'), findsOneWidget);

    // Enter phone number
    final additionalPhoneField = find.widgetWithText(TextField, '');
    await tester.enterText(additionalPhoneField.first, '+91 98765 00001');
    await tester.pumpAndSettle();
    expect(find.text('+91 98765 00001'), findsOneWidget);

    // Remove the additional phone
    final removeBtn = find.byIcon(Icons.remove_circle_outline);
    expect(removeBtn, findsOneWidget);
    await tester.tap(removeBtn);
    await tester.pumpAndSettle();

    expect(find.text('Additional phone 1'), findsNothing);
  });
}
