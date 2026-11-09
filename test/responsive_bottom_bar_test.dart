import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/constants/app_colors.dart';
import 'package:billx/features/account/presentation/pages/invoice_settings_page.dart';
import 'package:billx/features/account/presentation/pages/my_details_page.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/core/di/injection_container.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  testWidgets('ResponsiveBottomBar constrains width on Tablet (820 x 1180)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: InvoiceSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    final btnFinder = find.widgetWithText(ElevatedButton, 'Edit Invoice Settings');
    expect(btnFinder, findsOneWidget);

    final btnSize = tester.getSize(btnFinder);
    // Button width must be constrained to 720dp (or less), NOT 820dp!
    expect(btnSize.width, lessThanOrEqualTo(720.0));
    expect(btnSize.width, greaterThan(600.0));

    // Verify background color is vibrant primary blue
    final btn = tester.widget<ElevatedButton>(btnFinder);
    final bg = btn.style?.backgroundColor?.resolve({});
    expect(bg, equals(AppColors.primaryBlue));
  });

  testWidgets('Business Details (MyDetailsPage) button is constrained and primary blue on Tablet',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: MyDetailsPage(
          profile: UserProfile(
            id: 'user_1',
            name: 'Merchant',
            storeName: '2222',
            initials: '22',
            phoneNumber: '+91 9999999999',
            email: 'contact@yourstore.com',
            gstin: '37AAAAA0000A1Z5',
            address: 'Visakhapatnam, Andhra Pradesh',
            upiId: 'merchant@upi',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final btnFinder = find.widgetWithText(ElevatedButton, 'Edit Details');
    expect(btnFinder, findsOneWidget);

    final btnSize = tester.getSize(btnFinder);
    // Button width must be constrained to 720dp (or less), NOT 820dp!
    expect(btnSize.width, lessThanOrEqualTo(720.0));
    expect(btnSize.width, greaterThan(600.0));

    // Verify background color is vibrant primary blue
    final btn = tester.widget<ElevatedButton>(btnFinder);
    final bg = btn.style?.backgroundColor?.resolve({});
    expect(bg, equals(AppColors.primaryBlue));
  });

  testWidgets('ResponsiveBottomBar constrains width on Desktop Landscape (1280 x 800)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: InvoiceSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    final btnFinder = find.widgetWithText(ElevatedButton, 'Edit Invoice Settings');
    expect(btnFinder, findsOneWidget);

    final btnSize = tester.getSize(btnFinder);
    // Button width must be constrained to 760dp, NOT 1280dp!
    expect(btnSize.width, lessThanOrEqualTo(760.0));
    expect(btnSize.width, greaterThan(700.0));
  });

  testWidgets('ResponsiveBottomBar remains full-width on Mobile (390 x 844)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: InvoiceSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    final btnFinder = find.widgetWithText(ElevatedButton, 'Edit Invoice Settings');
    expect(btnFinder, findsOneWidget);

    final btnSize = tester.getSize(btnFinder);
    // On mobile, spans 390 - (20 * 2 padding) = 350dp
    expect(btnSize.width, equals(350.0));
  });
}
