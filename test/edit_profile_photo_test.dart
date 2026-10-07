import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/services/image_picker_service.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/pages/edit_profile_page.dart';

void main() {
  setUp(() {
    ImagePickerService.mockPicker = (context, source) async {
      return File('new_profile_picture.png');
    };
  });

  tearDown(() {
    ImagePickerService.mockPicker = null;
  });

  final testProfileWithoutPhoto = const UserProfile(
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

  final testProfileWithPhoto = const UserProfile(
    id: 'user_1',
    name: 'Ananya Sharma',
    storeName: 'Ananya Stores',
    initials: 'AS',
    phoneNumber: '+91 98765 43210',
    email: 'ananya@billx.app',
    gstin: '29ABCDE1234F1Z5',
    address: '123 Market St',
    upiId: 'ananya@upi',
    photoPath: 'existing_photo.png',
  );

  testWidgets('EditProfilePage displays "Add profile picture" when photo is null',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EditProfilePage(
          profile: testProfileWithoutPhoto,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add profile picture'), findsOneWidget);
    expect(find.text('Change profile photo'), findsNothing);
  });

  testWidgets('EditProfilePage displays "Change profile photo" when photo exists',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EditProfilePage(
          profile: testProfileWithPhoto,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Change profile photo'), findsOneWidget);
    expect(find.text('Add profile picture'), findsNothing);
  });

  testWidgets(
      'Tapping button shows modal with Take Live Photo & Choose from Gallery, and updates to Change profile photo',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EditProfilePage(
          profile: testProfileWithoutPhoto,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap "Add profile picture"
    await tester.tap(find.text('Add profile picture'));
    await tester.pumpAndSettle();

    // Verify modal options are shown
    expect(find.text('Profile Picture'), findsOneWidget);
    expect(find.text('Take Live Photo'), findsOneWidget);
    expect(find.text('Choose from Gallery'), findsOneWidget);

    // Tap "Choose from Gallery"
    await tester.tap(find.text('Choose from Gallery'));
    await tester.pumpAndSettle();

    // Verify button state has changed to "Change profile photo"
    expect(find.text('Change profile photo'), findsOneWidget);
    expect(find.text('Add profile picture'), findsNothing);
  });
}

