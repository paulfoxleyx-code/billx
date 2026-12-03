import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../dashboard/presentation/pages/main_navigation_shell.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../pages/welcome_page.dart';
import '../pages/select_business_type_page.dart';
import '../pages/select_printing_mode_page.dart';
import '../pages/business_setup_page.dart';
import '../pages/business_tax_location_page.dart';
import '../pages/setup_complete_page.dart';

/// Startup Gatekeeper widget that dynamically determines whether to open
/// the onboarding flow ([WelcomePage]) for new/unauthenticated users or
/// the main dashboard ([MainNavigationShell]) for returning/authenticated users.
class AppStartupGate extends StatefulWidget {
  final bool? isAuthenticated;

  const AppStartupGate({
    super.key,
    this.isAuthenticated,
  });

  @override
  State<AppStartupGate> createState() => _AppStartupGateState();
}

class _AppStartupGateState extends State<AppStartupGate> {
  OnboardingStep? _persistedOnboardingStep;

  @override
  void initState() {
    super.initState();
    if (widget.isAuthenticated == null) {
      try {
        InjectionContainer.preferencesLocalDataSource
            .getOnboardingStep()
            .then((step) {
          if (mounted && step != null) {
            setState(() {
              _persistedOnboardingStep = step;
            });
          }
        });
      } catch (_) {}

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final bloc = context.read<AccountBloc>();
        if (bloc.state is AccountInitialState) {
          bloc.add(const CheckAuthStatusEvent());
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isAuthenticated != null) {
      return widget.isAuthenticated!
          ? const MainNavigationShell()
          : const WelcomePage();
    }

    return BlocBuilder<AccountBloc, AccountState>(
      builder: (context, state) {
        if (state is AccountLoadedState) {
          // If merchant has fully completed onboarding (clicked "Open Home"), open Home Dashboard
          if (state.preferences.isOnboardingCompleted) {
            return const MainNavigationShell();
          }
          // Otherwise, resume at whichever onboarding screen was in progress
          return _resolveOnboardingStep(state);
        } else if (state is AccountUnauthenticatedState ||
            state is AccountLoggedOutState) {
          return const WelcomePage();
        } else if (state is AccountErrorState) {
          // Fallback to onboarding on error
          return const WelcomePage();
        }

        // Show branded startup splash while verifying status
        return _buildSplashScreen();
      },
    );
  }

  Widget _resolveOnboardingStep(AccountLoadedState state) {
    final prefs = state.preferences;
    final profile = state.profile;
    final step = _persistedOnboardingStep;

    if (step == OnboardingStep.completed || prefs.isOnboardingCompleted) {
      return const MainNavigationShell();
    }
    if (step == OnboardingStep.setupComplete) {
      return _buildSetupCompletePage(prefs, profile);
    }
    if (step == OnboardingStep.locationTax) {
      return _buildLocationTaxPage(prefs, profile);
    }
    if (step == OnboardingStep.businessSetup) {
      return BusinessSetupPage(
        initialBillingType: prefs.billingType,
        initialBusinessType: prefs.businessType,
        initialBusinessCategory: prefs.businessCategory,
      );
    }
    if (step == OnboardingStep.printingMode) {
      return _buildPrintingModePage(prefs);
    }
    if (step == OnboardingStep.businessType) {
      return const SelectBusinessTypePage();
    }

    // Fallback inference when no explicit step key was persisted
    if (prefs.country.isNotEmpty &&
        prefs.state.isNotEmpty &&
        prefs.city.isNotEmpty &&
        profile.storeName.isNotEmpty) {
      return _buildSetupCompletePage(prefs, profile);
    }

    if (profile.storeName.isNotEmpty && profile.name.isNotEmpty) {
      return _buildLocationTaxPage(prefs, profile);
    }

    if (prefs.businessCategory.isNotEmpty &&
        prefs.businessCategory != 'Grocery & Supermarket') {
      return _buildPrintingModePage(prefs);
    }

    return const SelectBusinessTypePage();
  }

  SetupCompletePage _buildSetupCompletePage(
    OnboardingPreferences prefs,
    UserProfile profile,
  ) {
    return SetupCompletePage(
      ownerName: profile.name.isNotEmpty
          ? profile.name.split(' ').first
          : 'there',
      businessName:
          profile.storeName.isNotEmpty ? profile.storeName : 'Your Store',
      businessType: prefs.businessType,
      businessCategory: prefs.businessCategory,
    );
  }

  BusinessTaxLocationPage _buildLocationTaxPage(
    OnboardingPreferences prefs,
    UserProfile profile,
  ) {
    return BusinessTaxLocationPage(
      businessName: profile.storeName,
      ownerName: profile.name,
      businessCategory: prefs.businessCategory,
      initialCountry: prefs.country.isNotEmpty ? prefs.country : 'India',
      initialState: prefs.state,
      initialCity: prefs.city,
      initialTaxRegistration: prefs.taxRegistration.isNotEmpty
          ? prefs.taxRegistration
          : 'Registered',
      initialTaxId: prefs.taxId.isNotEmpty ? prefs.taxId : profile.gstin,
      selectedBillingType: prefs.billingType,
      selectedBusinessType: prefs.businessType,
      isCustomCategory: prefs.isCustomCategory,
    );
  }

  SelectPrintingModePage _buildPrintingModePage(OnboardingPreferences prefs) {
    return SelectPrintingModePage(
      businessType: prefs.businessType,
      businessCategory: prefs.businessCategory,
      isCustomCategory: prefs.isCustomCategory,
      initialBillingType: prefs.billingType,
      initialPaperSize: prefs.paperSize,
      initialInvoiceLayout: prefs.invoiceLayout,
    );
  }

  Widget _buildSplashScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF0F3E99),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A0F3E99),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'BX',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 28,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'BillX',
              style: AppTextStyles.storeTitle.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0F3E99)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
