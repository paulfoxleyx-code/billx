import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/logo_removed_page.dart';
import 'package:billx/features/account/presentation/pages/remove_logo_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    String storeName = 'Ananya Stores',
    String address = 'Market Road, Irinjalakuda',
    String gstin = '32ABCDE1234F1Z5',
    VoidCallback? onUploadNewLogo,
    VoidCallback? onDone,
    VoidCallback? onBack,
    VoidCallback? onAvatarTap,
  }) {
    return MaterialApp(
      home: LogoRemovedPage(
        storeName: storeName,
        address: address,
        gstin: gstin,
        onUploadNewLogo: onUploadNewLogo,
        onDone: onDone,
        onBack: onBack,
        onAvatarTap: onAvatarTap,
      ),
    );
  }

  testWidgets('LogoRemovedPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header elements
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Logo Removed'), findsOneWidget);
    expect(find.text('Business name only'), findsOneWidget);
    expect(find.text('AV'), findsOneWidget);

    // 2. Main content & Business Preview Card
    expect(find.text('Logo removed'), findsOneWidget);
    expect(
      find.text('New documents will show Ananya Stores as a text heading.'),
      findsOneWidget,
    );
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Market Road, Irinjalakuda'), findsOneWidget);
    expect(find.text('GSTIN: 32ABCDE1234F1Z5'), findsOneWidget);

    // 3. Actions
    expect(find.text('Upload a new logo'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('LogoRemovedPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Logo Removed'), findsOneWidget);
    expect(find.text('Business name only'), findsOneWidget);
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Upload a new logo'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('Tapping Upload a new logo triggers onUploadNewLogo callback', (WidgetTester tester) async {
    bool uploadTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onUploadNewLogo: () => uploadTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload a new logo'));
    await tester.pumpAndSettle();

    expect(uploadTapped, isTrue);
  });

  testWidgets('Tapping Done triggers onDone callback', (WidgetTester tester) async {
    bool doneTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onDone: () => doneTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(doneTapped, isTrue);
  });

  testWidgets('Tapping back button triggers onBack callback', (WidgetTester tester) async {
    bool backTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onBack: () => backTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(backTapped, isTrue);
  });

  testWidgets('Tapping avatar triggers onAvatarTap callback', (WidgetTester tester) async {
    bool avatarTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onAvatarTap: () => avatarTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('AV'));
    await tester.pumpAndSettle();

    expect(avatarTapped, isTrue);
  });

  testWidgets('RemoveLogoPage tapping Remove Logo navigates to LogoRemovedPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: RemoveLogoPage()));
    await tester.pumpAndSettle();

    // Tap the Remove Logo button in bottom bar
    await tester.tap(find.widgetWithText(ElevatedButton, 'Remove Logo'));
    await tester.pumpAndSettle();

    expect(find.byType(LogoRemovedPage), findsOneWidget);
    expect(find.text('Business name only'), findsOneWidget);
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });
}
