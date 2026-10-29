import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/my_logo_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  testWidgets(
    'MyLogoPage tapping Remove logo shows popup dialog and keeps or removes logo',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
          child: const MaterialApp(home: MyLogoPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial state
      expect(find.text('My Logo'), findsOneWidget);
      expect(find.text('Remove logo'), findsOneWidget);
      expect(find.text('Current logo'), findsOneWidget);
      expect(find.text('Use business name only'), findsOneWidget);

      // Tap 'Remove logo'
      await tester.tap(find.text('Remove logo'));
      await tester.pumpAndSettle();

      // Popup dialog should be visible on screen
      expect(find.text('Remove your current logo?'), findsOneWidget);
      expect(
        find.text(
          'New invoices and quotations will show your business name without a logo. Documents already shared will stay the same.',
        ),
        findsOneWidget,
      );
      expect(find.text('You can upload another logo at any time.'), findsOneWidget);
      expect(find.text('Keep Logo'), findsOneWidget);
      expect(find.text('Remove Logo'), findsOneWidget);

      // Tap 'Keep Logo' to cancel
      await tester.tap(find.text('Keep Logo'));
      await tester.pumpAndSettle();

      // Dialog should be gone, logo still intact
      expect(find.text('Remove your current logo?'), findsNothing);
      expect(find.text('Current logo'), findsOneWidget);
      expect(find.text('Use business name only'), findsOneWidget);

      // Tap 'Remove logo' again to confirm removal
      await tester.tap(find.text('Remove logo'));
      await tester.pumpAndSettle();

      expect(find.text('Remove your current logo?'), findsOneWidget);

      // Tap 'Remove Logo' in popup dialog
      await tester.tap(find.text('Remove Logo'));
      await tester.pumpAndSettle();

      // Dialog dismissed
      expect(find.text('Remove your current logo?'), findsNothing);

      // Confirmation SnackBar appears
      expect(
        find.text('Logo removed. Business name will be used on bills.'),
        findsOneWidget,
      );

      // In-place UI updated
      expect(find.text('No logo (Business name only)'), findsOneWidget);
      expect(find.text('Logo removed · Business name active'), findsOneWidget);
    },
  );
}
