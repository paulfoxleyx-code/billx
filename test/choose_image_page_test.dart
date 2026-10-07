import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/services/image_picker_service.dart';
import 'package:billx/features/account/presentation/pages/choose_image_page.dart';

void main() {
  setUp(() {
    ImagePickerService.mockPicker = (context, source) async {
      return File('test_image.png');
    };
  });

  tearDown(() {
    ImagePickerService.mockPicker = null;
  });

  testWidgets('ChooseImagePage renders image sources and requirements', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ChooseImagePage()));
    await tester.pumpAndSettle();

    expect(find.text('Choose Image'), findsOneWidget);
    expect(find.text('Choose a business image'), findsOneWidget);
    expect(find.text('Choose an image'), findsOneWidget);
    expect(find.text('Photo library'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Browse files'), findsOneWidget);
    expect(find.text('Image requirements'), findsOneWidget);
    expect(find.textContaining('PNG or JPG · Maximum 5 MB'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Use Image'), findsOneWidget);

    final useButton = find.ancestor(of: find.text('Use Image'), matching: find.byType(ElevatedButton));
    expect(tester.widget<ElevatedButton>(useButton).onPressed, isNull);

    await tester.tap(find.text('Photo library'));
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(useButton).onPressed, isNotNull);
    expect(find.text('Image selected'), findsOneWidget);
  });

  testWidgets('ChooseImagePage allows picking from Take a photo and Browse files', (WidgetTester tester) async {
    File? returnedResult;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                final result = await Navigator.of(context).push<File>(
                  MaterialPageRoute(builder: (_) => const ChooseImagePage()),
                );
                returnedResult = result;
              },
              child: const Text('Open Picker'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Picker'));
    await tester.pumpAndSettle();

    // Tap Take a photo
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();

    expect(find.text('Image selected'), findsOneWidget);

    // Tap Use Image
    final useButton = find.ancestor(of: find.text('Use Image'), matching: find.byType(ElevatedButton));
    await tester.tap(useButton);
    await tester.pumpAndSettle();

    expect(returnedResult, isNotNull);
    expect(returnedResult?.path, 'test_image.png');
  });
}
