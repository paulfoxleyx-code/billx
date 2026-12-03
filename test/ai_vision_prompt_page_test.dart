import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/config/feature_flags.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/app_settings_page.dart';
import 'package:billx/features/ai_assistant/domain/entities/ai_vision_models.dart';
import 'package:billx/features/ai_assistant/presentation/bloc/ai_vision_bloc.dart';
import 'package:billx/features/ai_assistant/presentation/bloc/ai_vision_event.dart';
import 'package:billx/features/ai_assistant/presentation/pages/ai_vision_prompt_page.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:billx/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:billx/features/dashboard/presentation/widgets/ai_assistant_banner_card.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
    FeatureFlags.setTestOverrides(enableAiAssistant: true);
  });

  tearDown(() {
    FeatureFlags.resetTestOverrides();
  });

  Widget buildAiVisionTestWidget({Size size = const Size(390, 844)}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AiVisionBloc>(
              create: (_) => InjectionContainer.createAiVisionBloc(),
            ),
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: const AiVisionPromptPage(),
        ),
      ),
    );
  }

  testWidgets(
      'AiVisionPromptPage renders mobile portrait view (390 x 844) with CommonAppBar and all cards',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildAiVisionTestWidget());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Verify CommonAppBar
    expect(find.text('AI Vision & Prompt'), findsOneWidget);
    expect(find.text('Upload photo or instruct AI'), findsOneWidget);
    expect(find.text('AI ACTIVE'), findsOneWidget);

    // Verify Initial Empty State (no dummy model preloaded)
    expect(find.text('0 of 1 slot used'), findsOneWidget);
    expect(find.text('Upload or snap a photo'), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Upload Image'), findsOneWidget);
    expect(find.text('SELECTED PHOTO'), findsNothing);
    expect(find.text('sunset_landscape.jpg'), findsNothing);

    // Verify Prompt Card
    expect(find.text('AI PROMPT & INSTRUCTIONS'), findsOneWidget);
    expect(find.text('Vision v2.4'), findsOneWidget);
    expect(find.text('Multimodal AI ready'), findsOneWidget);
    expect(find.text('Ask AI / Generate'), findsOneWidget);
    expect(find.text('Describe image'), findsOneWidget);
    expect(find.text('Enhance & restore'), findsOneWidget);
    expect(find.text('Extract text & items'), findsOneWidget);

    // Verify Bottom Action Bar
    expect(find.text('Process with AI'), findsOneWidget);
    expect(find.text('Choose a photo to analyze'), findsOneWidget);

    // Select a photo and verify Selected Photo Card appears in place of upload card
    final bloc = tester
        .element(find.byType(AiVisionPromptPage))
        .read<AiVisionBloc>();
    bloc.add(const SelectPhotoEvent(AiPhotoAsset(
      fileName: 'user_uploaded_item.jpg',
      fileSizeBytes: 2048576,
    )));
    await tester.pumpAndSettle();

    expect(find.text('1 of 1 slot used'), findsOneWidget);
    expect(find.text('SELECTED PHOTO'), findsOneWidget);
    expect(find.text('Image Ready'), findsOneWidget);
    expect(find.text('user_uploaded_item.jpg'), findsOneWidget);
    expect(find.text('Replace'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('Upload or snap a photo'), findsNothing);
    expect(
        find.text('Take another photo or change prompt'), findsOneWidget);
  });

  testWidgets(
      'AiVisionPromptPage renders balanced 2-column landscape view (1024 x 768)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      buildAiVisionTestWidget(size: const Size(1024, 768)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Left Column header in initial state
    expect(find.text('MEDIA INPUT & ASSETS'), findsOneWidget);
    expect(find.text('0 of 1 slot used'), findsOneWidget);

    // Left Column cards: Upload card shown, selected photo card hidden
    expect(find.text('Upload or snap a photo'), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('SELECTED PHOTO'), findsNothing);

    // Right Column cards
    expect(find.text('AI PROMPT & INSTRUCTIONS'), findsOneWidget);
    expect(find.text('Process with AI'), findsOneWidget);

    // Select a photo in landscape mode
    final bloc = tester
        .element(find.byType(AiVisionPromptPage))
        .read<AiVisionBloc>();
    bloc.add(const SelectPhotoEvent(AiPhotoAsset(
      fileName: 'camera_capture.jpg',
      fileSizeBytes: 2048576,
    )));
    await tester.pumpAndSettle();

    // Verify 1 of 1 slot used, selected photo card appears and upload card is replaced
    expect(find.text('1 of 1 slot used'), findsOneWidget);
    expect(find.text('SELECTED PHOTO'), findsOneWidget);
    expect(find.text('camera_capture.jpg'), findsOneWidget);
    expect(find.text('Upload Different Image'), findsOneWidget);
    expect(find.text('Upload or snap a photo'), findsNothing);
  });

  testWidgets(
      'Tapping preset chip updates prompt and Ask AI generates analysis insights',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildAiVisionTestWidget());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Select a photo so Process with AI succeeds
    final bloc = tester
        .element(find.byType(AiVisionPromptPage))
        .read<AiVisionBloc>();
    bloc.add(const SelectPhotoEvent(AiPhotoAsset(
      fileName: 'product_sample.jpg',
      fileSizeBytes: 2048576,
    )));
    await tester.pumpAndSettle();

    // Scroll and tap preset "Describe image"
    await tester.ensureVisible(find.text('Describe image'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Describe image'));
    await tester.pumpAndSettle();

    // Trigger AI Generation (with 650ms delay simulation)
    await tester.tap(find.text('Process with AI'));
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();

    // Verify Insights Card rendered
    expect(find.text('AI GENERATED INSIGHTS / CONTENT'), findsOneWidget);
    expect(find.text('Analysis Complete'), findsOneWidget);
    expect(find.text('Visual Analysis & Scene Summary'), findsOneWidget);
    expect(find.text('99.4% Match'), findsOneWidget);
    expect(find.text('KEY ELEMENTS & TAGS'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Regenerate'), findsOneWidget);
  });

  testWidgets(
      'AppSettingsPage includes AI Vision Assistant toggle and direct navigation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: const AppSettingsPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Verify AI section
    expect(find.text('AI & Automation'), findsOneWidget);
    expect(find.text('AI Vision & Prompt Assistant'), findsOneWidget);
    expect(find.text('Open AI Vision & Prompt Assistant'), findsOneWidget);
  });

  testWidgets(
      'DashboardPage shows AiAssistantBannerCard and tapping it navigates to AiVisionPromptPage',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<DashboardBloc>(
            create: (_) => InjectionContainer.createDashboardBloc(),
          ),
          BlocProvider<AccountBloc>(
            create: (_) => InjectionContainer.createAccountBloc(),
          ),
          BlocProvider<AiVisionBloc>(
            create: (_) => InjectionContainer.createAiVisionBloc(),
          ),
        ],
        child: const MaterialApp(
          home: DashboardPage(showHeader: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Find the banner on the Dashboard
    expect(find.byType(AiAssistantBannerCard), findsOneWidget);
    expect(find.text('AI Vision & Prompt'), findsOneWidget);

    // Tap to navigate to AI Vision page
    await tester.ensureVisible(find.byType(AiAssistantBannerCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AiAssistantBannerCard));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Verify navigation reached AiVisionPromptPage
    expect(find.byType(AiVisionPromptPage), findsOneWidget);
    expect(find.text('Upload photo or instruct AI'), findsOneWidget);
  });
}
