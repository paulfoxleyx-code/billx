import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/image_picker_service.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/features/account/presentation/pages/choose_image_page.dart';
import 'package:billx/features/account/presentation/pages/edit_profile_page.dart';
import 'package:billx/features/account/presentation/pages/my_details_page.dart';
import 'package:billx/features/account/presentation/pages/my_logo_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
    ImagePickerService.mockPicker = (context, source) async {
      return File('landscape_test_image.png');
    };
  });

  tearDown(() {
    ImagePickerService.mockPicker = null;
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
    photoPath: null,
  );

  testWidgets(
      'AccountPage renders balanced 2-column layout in Landscape / Tablet (1024 x 768)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pumpAndSettle();

    // Verify both columns exist simultaneously
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Settings & Preferences'), findsOneWidget);
    expect(find.text('Business Details'), findsOneWidget);
    expect(find.text('My Logo'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets(
      'EditProfilePage renders 2-column landscape layout (1024 x 768)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: EditProfilePage(profile: testProfile),
      ),
    );
    await tester.pumpAndSettle();

    // Left Column: Photo card
    expect(find.text('Add profile picture'), findsOneWidget);
    expect(
        find.textContaining('Your owner profile is separate'), findsOneWidget);

    // Right Column: Personal details form
    expect(find.text('Personal Details'), findsOneWidget);
    expect(find.text('Owner name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Mobile'), findsOneWidget);
    expect(find.text('Edit Details'), findsOneWidget);
  });

  testWidgets(
      'MyLogoPage renders 2-column landscape layout (1024 x 768)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(home: MyLogoPage()),
    );
    await tester.pumpAndSettle();

    // Left Column: Logo preview and buttons
    expect(find.text('Upload new logo'), findsOneWidget);
    expect(find.text('Preview on invoice'), findsOneWidget);
    expect(find.text('Remove logo'), findsOneWidget);

    // Right Column: Guidelines and invoice toggle
    expect(find.text('Logo guidelines'), findsOneWidget);
    expect(find.textContaining('PNG or JPG · Up to 5 MB'), findsOneWidget);
    expect(find.text('Where should your logo appear?'), findsOneWidget);
    expect(find.text('Both Formats'), findsOneWidget);
    expect(find.text('Show on invoices'), findsNothing);
    expect(find.text('Show on thermal receipts'), findsNothing);
    expect(find.text('Save Logo'), findsOneWidget);
  });

  testWidgets(
      'ChooseImagePage renders 2-column landscape layout (1024 x 768)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(home: ChooseImagePage()),
    );
    await tester.pumpAndSettle();

    // Left Column: 3 sources
    expect(find.text('Choose an image'), findsOneWidget);
    expect(find.text('Photo library'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Browse files'), findsOneWidget);

    // Right Column: Image preview placeholder & requirements
    expect(find.text('No image selected yet'), findsOneWidget);
    expect(find.text('Image requirements'), findsOneWidget);
    expect(find.textContaining('PNG or JPG · Maximum 5 MB'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Use Image'), findsOneWidget);
  });

  testWidgets(
      'MyDetailsPage renders 2-column landscape layout (1024 x 768)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: MyDetailsPage(profile: testProfile),
      ),
    );
    await tester.pumpAndSettle();

    // Left Column: Business details
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Legal business name'), findsNothing);
    expect(find.text('Domain'), findsOneWidget);
    expect(find.text('Company mail'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Add additional phone number'), findsOneWidget);

    // Right Column: Tax details
    expect(find.text('Tax details'), findsOneWidget);
    expect(find.text('GST registration'), findsOneWidget);
    expect(find.text('GSTIN'), findsOneWidget);
    expect(find.text('Edit Details'), findsOneWidget);
  });
}
