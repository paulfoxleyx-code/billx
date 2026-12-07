import 'package:billx/core/config/feature_flags.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/country_tax_config.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/app_settings_page.dart';
import 'package:billx/features/account/presentation/pages/select_printing_mode_page.dart';
import 'package:billx/features/account/presentation/pages/thermal_printer_settings_page.dart';
import 'package:billx/features/ai_assistant/data/repositories/ai_vision_repository_impl.dart';
import 'package:billx/features/ai_assistant/domain/entities/ai_vision_models.dart';
import 'package:billx/features/ai_assistant/presentation/bloc/ai_vision_bloc.dart';
import 'package:billx/features/ai_assistant/presentation/pages/ai_vision_prompt_page.dart';
import 'package:billx/features/billing/data/datasources/billing_mock_datasource.dart';
import 'package:billx/features/dashboard/data/datasources/dashboard_mock_datasource.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:billx/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:billx/features/dashboard/presentation/widgets/ai_assistant_banner_card.dart';
import 'package:billx/features/dashboard/presentation/widgets/sync_status_card.dart';
import 'package:billx/features/parties/data/datasources/parties_mock_datasource.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _TrackingDashboardDataSource extends DashboardMockDataSource {
  int syncCalls = 0;

  @override
  Future<void> triggerSync() async {
    syncCalls++;
    await super.triggerSync();
  }
}

void main() {
  setUp(() {
    FeatureFlags.resetTestOverrides();
    InjectionContainer.init();
  });

  tearDown(() {
    FeatureFlags.resetTestOverrides();
    DashboardMockDataSource.enableDemoRecentBills = false;
    BillingMockDataSource.enableDemoInvoices = false;
    PartiesMockDataSource.enableDemoParties = false;
    ProductsMockDataSource.enableDemoProducts = false;
    QuickBillMockDataSource.enableDemoLastSale = false;
  });

  group('Phase 5 FeatureFlags defaults and release locks', () {
    test('all four experimental/demo flags default to false', () {
      expect(FeatureFlags.enableSync, isFalse);
      expect(FeatureFlags.enableAiAssistant, isFalse);
      expect(FeatureFlags.enableUsbPrinting, isFalse);
      expect(FeatureFlags.enableDemoData, isFalse);
    });

    test('release mode forces all feature flags and demo data toggles OFF', () {
      FeatureFlags.setTestOverrides(
        isReleaseOverride: true,
        enableSync: true,
        enableAiAssistant: true,
        enableUsbPrinting: true,
        enableDemoData: true,
      );

      DashboardMockDataSource.enableDemoRecentBills = true;
      BillingMockDataSource.enableDemoInvoices = true;
      PartiesMockDataSource.enableDemoParties = true;
      ProductsMockDataSource.enableDemoProducts = true;
      QuickBillMockDataSource.enableDemoLastSale = true;

      expect(FeatureFlags.enableSync, isFalse);
      expect(FeatureFlags.enableAiAssistant, isFalse);
      expect(FeatureFlags.enableUsbPrinting, isFalse);
      expect(FeatureFlags.enableDemoData, isFalse);

      expect(DashboardMockDataSource.enableDemoRecentBills, isFalse);
      expect(BillingMockDataSource.enableDemoInvoices, isFalse);
      expect(PartiesMockDataSource.enableDemoParties, isFalse);
      expect(ProductsMockDataSource.enableDemoProducts, isFalse);
      expect(QuickBillMockDataSource.enableDemoLastSale, isFalse);
    });

    test('ENABLE_DEMO_DATA turns on demo data toggles in debug only', () {
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableDemoData: true,
      );

      expect(DashboardMockDataSource.enableDemoRecentBills, isTrue);
      expect(BillingMockDataSource.enableDemoInvoices, isTrue);
      expect(PartiesMockDataSource.enableDemoParties, isTrue);
      expect(ProductsMockDataSource.enableDemoProducts, isTrue);
      expect(QuickBillMockDataSource.enableDemoLastSale, isTrue);
    });
  });

  group('Sync gate (SyncStatusCard & TriggerSyncEvent)', () {
    test('TriggerSyncEvent is a no-op when enableSync is false and triggers when true', () async {
      final trackingDs = _TrackingDashboardDataSource();
      InjectionContainer.init(dashboardDataSourceParam: trackingDs);

      final bloc = InjectionContainer.createDashboardBloc();
      addTearDown(bloc.close);
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(bloc.state, isA<DashboardLoadedState>());

      bloc.add(const TriggerSyncEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(trackingDs.syncCalls, 0);

      FeatureFlags.setTestOverrides(isReleaseOverride: false, enableSync: true);
      bloc.add(const TriggerSyncEvent());
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(trackingDs.syncCalls, 1);
    });

    testWidgets('DashboardPage renders real Excel Backup SyncStatusCard and hides fake offline sales sync copy', (tester) async {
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
          child: const MaterialApp(home: DashboardPage(showHeader: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SyncStatusCard), findsOneWidget);
      expect(find.text('Excel Backup'), findsOneWidget);
      expect(find.text('All sales synced'), findsNothing);
      expect(find.textContaining('offline sales queued'), findsNothing);

      FeatureFlags.setTestOverrides(isReleaseOverride: true, enableSync: false);
      await tester.pumpWidget(
        MultiBlocProvider(
          key: UniqueKey(),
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
          child: const MaterialApp(home: DashboardPage(showHeader: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SyncStatusCard), findsOneWidget);
      expect(find.text('Excel Backup'), findsOneWidget);
      expect(find.text('All sales synced'), findsNothing);
    });
  });

  group('AI Vision gate (repository & all entry points)', () {
    test('AiVisionRepositoryImpl refuses canned insights when enableAiAssistant is false', () async {
      final repo = AiVisionRepositoryImpl();
      await expectLater(
        repo.processVisionAndPrompt(
          photo: const AiPhotoAsset(fileName: 'a.jpg', fileSizeBytes: 1024),
          prompt: 'Describe product',
        ),
        throwsUnsupportedError,
      );
    });

    testWidgets('AI Vision entry points are hidden on Dashboard, AppSettings, AddProduct, and disabled on AiVisionPromptPage', (tester) async {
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
            BlocProvider<ProductsBloc>(
              create: (_) => InjectionContainer.createProductsBloc(),
            ),
          ],
          child: const MaterialApp(home: AppSettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AI & Automation'), findsNothing);
      expect(find.text('Local backups and data downloads'), findsOneWidget);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
            BlocProvider<ProductsBloc>(
              create: (_) => InjectionContainer.createProductsBloc(),
            ),
          ],
          child: const MaterialApp(home: AddProductPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Auto-fill with AI Vision (Photo / Prompt)'),
        findsNothing,
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AiVisionBloc>(
              create: (_) => InjectionContainer.createAiVisionBloc(),
            ),
          ],
          child: const MaterialApp(home: AiVisionPromptPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AI ACTIVE'), findsNothing);
      expect(find.textContaining('Firebase AI Logic'), findsOneWidget);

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
          child: const MaterialApp(home: DashboardPage(showHeader: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AiAssistantBannerCard), findsNothing);
    });
  });

  group('USB printing gate & ZATCA label removal', () {
    testWidgets('SelectPrintingModePage and ThermalPrinterSettingsPage gate USB option behind enableUsbPrinting', (tester) async {
      expect(
        BillingType.thermal.description,
        isNot(contains('USB')),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: const MaterialApp(home: SelectPrintingModePage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('USB / Network POS'), findsNothing);
      expect(find.text('Bluetooth Wireless'), findsOneWidget);

      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableUsbPrinting: true,
      );
      expect(BillingType.thermal.description, contains('USB'));

      await tester.pumpWidget(
        MultiBlocProvider(
          key: UniqueKey(),
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: const MaterialApp(home: ThermalPrinterSettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('USB / Network POS'), findsOneWidget);
    });

    test('Saudi Arabia config uses VAT invoice label instead of unimplemented ZATCA claim', () {
      final sa = CountryTaxConfig.fromCountryName('Saudi Arabia');
      expect(sa.taxSystemName, 'VAT invoice (15%)');
      expect(sa.taxIdDescription, 'VAT invoice Tax Identification Number');
      expect(sa.taxSystemName.toUpperCase(), isNot(contains('ZATCA')));

      for (final country in CountryTaxConfig.supportedCountries) {
        expect(country.taxSystemName.toUpperCase(), isNot(contains('ZATCA')));
        expect(
          country.taxIdDescription.toUpperCase(),
          isNot(contains('ZATCA')),
        );
      }
    });
  });
}
