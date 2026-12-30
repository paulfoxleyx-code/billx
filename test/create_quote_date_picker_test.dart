import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/create_quote_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget createWidgetUnderTest() {
    return BlocProvider<AccountBloc>.value(
      value: InjectionContainer.createAccountBloc(),
      child: const MaterialApp(
        home: CreateQuotePage(),
      ),
    );
  }

  testWidgets('CreateQuotePage renders date picker for "Valid until" with calendar icon and default date', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Create Quote'), findsOneWidget);
    expect(find.text('Valid until'), findsOneWidget);
    // Shows the placeholder prompt instead of a hardcoded dummy date
    expect(find.text('Select validity date'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);
  });

  testWidgets('Tapping "Valid until" opens Flutter DatePicker dialog', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap on the Valid until date picker field
    await tester.tap(find.text('Select validity date'));
    await tester.pumpAndSettle();

    // Verify DatePickerDialog appears
    expect(find.byType(DatePickerDialog), findsOneWidget);

    // Cancel the dialog
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsNothing);
  });
}

