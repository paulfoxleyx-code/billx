import 'package:billx/core/config/auth_config.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/domain/repositories/account_repository.dart';
import 'package:billx/features/account/domain/usecases/check_auth_status_usecase.dart';
import 'package:billx/features/account/domain/usecases/get_onboarding_preferences_usecase.dart';
import 'package:billx/features/account/domain/usecases/get_user_profile_usecase.dart';
import 'package:billx/features/account/domain/usecases/logout_usecase.dart';
import 'package:billx/features/account/domain/usecases/save_onboarding_preferences_usecase.dart';
import 'package:billx/features/account/domain/usecases/set_auth_status_usecase.dart';
import 'package:billx/features/account/domain/usecases/update_user_profile_usecase.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/business_setup_page.dart';
import 'package:billx/features/account/presentation/pages/business_tax_location_page.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/account/presentation/pages/select_printing_mode_page.dart';
import 'package:billx/features/account/presentation/pages/setup_complete_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/verify_otp_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:billx/features/account/presentation/utils/onboarding_navigator.dart';
import 'package:billx/features/account/presentation/widgets/app_startup_gate.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FlakyAuthAccountRepo implements AccountRepository {
  final AccountRepository inner;
  bool shouldFail = true;

  _FlakyAuthAccountRepo(this.inner);

  @override
  Future<bool> isAuthenticated() async {
    if (shouldFail) {
      throw Exception('Temporary local storage read failure');
    }
    return inner.isAuthenticated();
  }

  @override
  Future<OnboardingPreferences> getPreferences() => inner.getPreferences();

  @override
  Future<UserProfileModel> getUserProfile() async =>
      UserProfileModel.fromEntity(await inner.getUserProfile());

  @override
  Future<void> logout() => inner.logout();

  @override
  Future<void> savePreferences(OnboardingPreferences preferences) =>
      inner.savePreferences(preferences);

  @override
  Future<void> sendOtp(String phoneNumber) => inner.sendOtp(phoneNumber);

  @override
  Future<void> setAuthenticated(bool value) => inner.setAuthenticated(value);

  @override
  Future<void> updateUserProfile(profile) => inner.updateUserProfile(profile);

  @override
  Future<bool> verifyOtp({required String phoneNumber, required String otp}) =>
      inner.verifyOtp(phoneNumber: phoneNumber, otp: otp);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late PreferencesLocalDataSourceImpl prefDs;
  late AccountLocalDataSource accountDs;

  Future<void> initPersistentEnv({bool initiallyAuth = false}) async {
    AuthConfig.setTestOverrides(demoAuth: true);
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    prefDs = PreferencesLocalDataSourceImpl(sp);
    if (initiallyAuth) {
      await prefDs.setAuthenticated(true);
    }
    accountDs = AccountLocalDataSource(
      sharedPreferences: sp,
      preferencesDataSource: prefDs,
    );
    db = AppDatabase(NativeDatabase.memory());
    InjectionContainer.init(
      db: db,
      isAuthenticated: initiallyAuth,
      preferencesDataSource: prefDs,
      accountDataSourceParam: accountDs,
      productsDataSourceParam: ProductsLocalDataSource(database: db),
    );
  }

  tearDown(() async {
    AuthConfig.resetTestOverrides();
    await db.close();
  });

  group('Phase 3 Post-OTP & Resume Routing', () {
    testWidgets('fresh install after OTP opens SelectBusinessTypePage',
        (tester) async {
      await initPersistentEnv();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const BillXApp(
          home: VerifyOtpPage(
            phoneNumber: '+91 9876543210',
            initialCode: '123456',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(SelectBusinessTypePage), findsOneWidget);
      expect(await prefDs.isAuthenticated(), isTrue);
      expect(await prefDs.getOnboardingStep(), OnboardingStep.businessType);
    });

    testWidgets('resumes at every saved OnboardingStep on cold restart',
        (tester) async {
      final stepExpectations = <(OnboardingStep, Type)>[
        (OnboardingStep.businessType, SelectBusinessTypePage),
        (OnboardingStep.printingMode, SelectPrintingModePage),
        (OnboardingStep.businessSetup, BusinessSetupPage),
        (OnboardingStep.locationTax, BusinessTaxLocationPage),
        (OnboardingStep.setupComplete, SetupCompletePage),
        (OnboardingStep.completed, MainNavigationShell),
      ];

      for (final (step, expectedType) in stepExpectations) {
        await initPersistentEnv(initiallyAuth: true);
        await prefDs.savePreferences(
          OnboardingPreferences(
            businessType: BusinessType.vendor,
            businessCategory: 'Grocery & Supermarket',
            country: 'India',
            state: 'Kerala',
            city: 'Kochi',
            isOnboardingCompleted: step == OnboardingStep.completed,
          ),
        );
        await prefDs.setOnboardingStep(step);
        await accountDs.updateUserProfile(
          const UserProfileModel(
            id: 'u1',
            name: 'Paul',
            storeName: 'Tech Mart',
            initials: 'PM',
            phoneNumber: '+91 9876543210',
            email: '',
            gstin: '',
            address: '',
            upiId: '',
            domain: '',
          ),
        );

        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpWidget(BillXApp(key: UniqueKey()));
        await tester.pumpAndSettle();

        expect(
          find.byType(expectedType),
          findsOneWidget,
          reason: 'Expected $expectedType when saved step is $step',
        );
        await db.close();
      }
      addTearDown(() => tester.binding.setSurfaceSize(null));
    });

    testWidgets('OTP login resumes at mid-onboarding steps without downgrading',
        (tester) async {
      final midSteps = <(OnboardingStep, Type)>[
        (OnboardingStep.printingMode, SelectPrintingModePage),
        (OnboardingStep.businessSetup, BusinessSetupPage),
        (OnboardingStep.locationTax, BusinessTaxLocationPage),
        (OnboardingStep.setupComplete, SetupCompletePage),
      ];

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final (step, expectedType) in midSteps) {
        await initPersistentEnv(initiallyAuth: false);
        await prefDs.savePreferences(
          const OnboardingPreferences(
            businessType: BusinessType.vendor,
            businessCategory: 'Grocery & Supermarket',
            country: 'India',
            state: 'Kerala',
            city: 'Kochi',
            isOnboardingCompleted: false,
          ),
        );
        await prefDs.setOnboardingStep(step);
        await prefDs.setLastAuthenticatedPhone('+91 9876543210');

        await tester.pumpWidget(
          BillXApp(
            key: UniqueKey(),
            home: const VerifyOtpPage(
              phoneNumber: '+91 9876543210',
              initialCode: '123456',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Verify & Continue'));
        await tester.pumpAndSettle();

        expect(
          find.byType(expectedType),
          findsOneWidget,
          reason: 'Expected $expectedType after OTP when saved step is $step',
        );
        expect(await prefDs.getOnboardingStep(), step);
        await db.close();
      }
    });

    testWidgets(
        'logout then login with SAME number preserves data & goes straight to Home',
        (tester) async {
      await initPersistentEnv(initiallyAuth: true);
      await prefDs.savePreferences(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          isOnboardingCompleted: true,
        ),
      );
      await prefDs.setOnboardingStep(OnboardingStep.completed);
      await prefDs.setLastAuthenticatedPhone('+91 9876543210');
      await accountDs.updateUserProfile(
        const UserProfileModel(
          id: 'u1',
          name: 'Paul',
          storeName: 'Sunrise Store',
          initials: 'PS',
          phoneNumber: '+91 9876543210',
          email: '',
          gstin: '',
          address: '',
          upiId: '',
          domain: '',
        ),
      );
      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'prod_keep',
          name: 'Signature Coffee',
          price: 199,
          unit: 'pack',
          stockQuantity: 10,
          category: 'Beverages',
        ),
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Logout cleanly
      await tester.pumpWidget(const BillXApp(home: ConfirmLogoutPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();

      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.byType(WelcomePage), findsNothing);
      expect(await prefDs.isAuthenticated(), isFalse);
      // Onboarding progress must survive logout
      expect((await prefDs.getPreferences()).isOnboardingCompleted, isTrue);

      // Log back in with SAME number -> must go straight to MainNavigationShell
      await tester.pumpWidget(
        BillXApp(
          key: UniqueKey(),
          home: const VerifyOtpPage(
            phoneNumber: '9876543210',
            initialCode: '123456',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigationShell), findsOneWidget);
      final products = await InjectionContainer.productsRepository.getProducts();
      expect(products.map((p) => p.name), contains('Signature Coffee'));
      expect(
        (await InjectionContainer.getUserProfileUseCase()).storeName,
        'Sunrise Store',
      );
    });

    testWidgets(
        'logout then login with DIFFERENT number resets onboarding & isolates local account data',
        (tester) async {
      await initPersistentEnv(initiallyAuth: true);
      await prefDs.savePreferences(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          isOnboardingCompleted: true,
        ),
      );
      await prefDs.setOnboardingStep(OnboardingStep.completed);
      await prefDs.setLastAuthenticatedPhone('+91 9876543210');
      await accountDs.updateUserProfile(
        const UserProfileModel(
          id: 'u1',
          name: 'Old Owner',
          storeName: 'Old Shop',
          initials: 'OO',
          phoneNumber: '+91 9876543210',
          email: '',
          gstin: '',
          address: '',
          upiId: '',
          domain: '',
        ),
      );
      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'prod_old',
          name: 'Old Account Item',
          price: 100,
          unit: 'piece',
          stockQuantity: 5,
          category: 'General',
        ),
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const BillXApp(
          home: VerifyOtpPage(
            phoneNumber: '+91 9111122222',
            initialCode: '123456',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(SelectBusinessTypePage), findsOneWidget);
      expect((await prefDs.getPreferences()).isOnboardingCompleted, isFalse);
      expect(await prefDs.getOnboardingStep(), OnboardingStep.businessType);
      expect(
        (await InjectionContainer.getUserProfileUseCase()).storeName,
        isEmpty,
      );
      expect(
        (await InjectionContainer.getUserProfileUseCase()).phoneNumber,
        '+91 9111122222',
      );
      expect(await InjectionContainer.productsRepository.getProducts(), isEmpty);
    });

    testWidgets(
        'startup AccountErrorState shows retry instead of WelcomePage and recovers cleanly',
        (tester) async {
      await initPersistentEnv(initiallyAuth: true);
      await prefDs.savePreferences(
        const OnboardingPreferences(isOnboardingCompleted: true),
      );
      await prefDs.setOnboardingStep(OnboardingStep.completed);

      final flakyRepo = _FlakyAuthAccountRepo(InjectionContainer.accountRepository);
      final flakyAccountBloc = AccountBloc(
        getUserProfileUseCase: GetUserProfileUseCase(flakyRepo),
        updateUserProfileUseCase: UpdateUserProfileUseCase(flakyRepo),
        logoutUseCase: LogoutUseCase(flakyRepo),
        checkAuthStatusUseCase: CheckAuthStatusUseCase(flakyRepo),
        setAuthStatusUseCase: SetAuthStatusUseCase(flakyRepo),
        getOnboardingPreferencesUseCase:
            GetOnboardingPreferencesUseCase(flakyRepo),
        saveOnboardingPreferencesUseCase:
            SaveOnboardingPreferencesUseCase(flakyRepo),
      );
      addTearDown(flakyAccountBloc.close);

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => InjectionContainer.createDashboardBloc()),
            BlocProvider(create: (_) => InjectionContainer.createBillingBloc()),
            BlocProvider(create: (_) => InjectionContainer.createQuickBillBloc()),
            BlocProvider(
              create: (_) => InjectionContainer.createInvoicePreviewBloc(),
            ),
            BlocProvider(create: (_) => InjectionContainer.createProductsBloc()),
            BlocProvider(create: (_) => InjectionContainer.createPartiesBloc()),
            BlocProvider<AccountBloc>.value(value: flakyAccountBloc),
            BlocProvider(create: (_) => InjectionContainer.createAiVisionBloc()),
          ],
          child: const MaterialApp(home: AppStartupGate()),
        ),
      );
      await tester.pumpAndSettle();

      // Must NOT send user to WelcomePage; must display Retry button
      expect(find.byType(WelcomePage), findsNothing);
      expect(find.text('Unable to load your account'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('startup_retry_button')),
        findsOneWidget,
      );

      // Recovery on Retry -> loads MainNavigationShell
      flakyRepo.shouldFail = false;
      await tester.tap(find.byKey(const ValueKey('startup_retry_button')));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigationShell), findsOneWidget);
    });

    test('OnboardingNavigator.phonesMatch handles formatting safely', () {
      expect(
        OnboardingNavigator.phonesMatch('+91 98765 43210', '+919876543210'),
        isTrue,
      );
      expect(
        OnboardingNavigator.phonesMatch('+91 9876543210', '9876543210'),
        isTrue,
      );
      expect(
        OnboardingNavigator.phonesMatch('+91 9876543210', '+91 9876543211'),
        isFalse,
      );
    });
  });
}
