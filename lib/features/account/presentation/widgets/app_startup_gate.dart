import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../dashboard/presentation/pages/main_navigation_shell.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../pages/pin_lock_page.dart';
import '../pages/sign_in_page.dart';
import '../pages/welcome_page.dart';
import '../utils/onboarding_navigator.dart';

/// Startup Gatekeeper widget that dynamically determines whether to open
/// [WelcomePage] (first install / fresh reinstall only), [SignInPage] (logged-out
/// returning install), or [MainNavigationShell] / resumed onboarding step.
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
  bool _hasSeenWelcome = false;
  bool _stepLoaded = false;
  bool _requiresPinUnlock = false;
  bool _pinUnlocked = false;
  bool _startupBackupChecked = false;

  void _scheduleInitialAutoBackupCheck() {
    if (_startupBackupChecked) return;
    if (!InjectionContainer.shouldRunAutoBackupTriggers) return;
    _startupBackupChecked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      InjectionContainer.backupScheduler
          .triggerNonBlockingStartOrResumeCheck();
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.isAuthenticated == null) {
      _loadStartupMetadata();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final bloc = context.read<AccountBloc>();
        if (bloc.state is AccountInitialState) {
          bloc.add(const CheckAuthStatusEvent());
        }
      });
    } else {
      _stepLoaded = true;
    }
  }

  Future<void> _loadStartupMetadata() async {
    OnboardingStep? step;
    bool hasSeenWelcome = false;
    bool requiresLock = false;
    try {
      final prefDs = InjectionContainer.preferencesLocalDataSource;
      step = await prefDs.getOnboardingStep();
      hasSeenWelcome = await prefDs.hasSeenWelcome();
      final pinService = InjectionContainer.pinStorageService;
      final hasPin = await pinService.hasPin();
      if (hasPin) {
        final settings = await pinService.getSecuritySettings();
        requiresLock = settings.appLockEnabled;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _persistedOnboardingStep = step;
      _hasSeenWelcome = hasSeenWelcome;
      _requiresPinUnlock = requiresLock;
      _stepLoaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isAuthenticated != null) {
      if (widget.isAuthenticated!) {
        _scheduleInitialAutoBackupCheck();
      }
      return widget.isAuthenticated!
          ? const MainNavigationShell()
          : const WelcomePage();
    }

    return BlocBuilder<AccountBloc, AccountState>(
      builder: (context, state) {
        if (state is AccountErrorState) {
          return _buildErrorScreen(context, state.message);
        }

        if (!_stepLoaded) {
          return _buildSplashScreen();
        }

        if (state is AccountLoadedState) {
          final target = OnboardingNavigator.resolveAppStartScreen(
            isAuthenticated: true,
            preferences: state.preferences,
            profile: state.profile,
            step: _persistedOnboardingStep,
          );
          if (target is MainNavigationShell) {
            _scheduleInitialAutoBackupCheck();
          }
          if (_requiresPinUnlock &&
              !_pinUnlocked &&
              target is MainNavigationShell) {
            return PinLockPage(
              onUnlocked: () {
                if (mounted) {
                  setState(() => _pinUnlocked = true);
                }
              },
            );
          }
          return target;
        } else if (state is AccountLoggedOutState) {
          return const SignInPage(showBackButton: false);
        } else if (state is AccountUnauthenticatedState) {
          return _hasSeenWelcome
              ? const SignInPage(showBackButton: false)
              : const WelcomePage();
        }

        // Show branded startup splash while verifying status
        return _buildSplashScreen();
      },
    );
  }

  Widget _buildErrorScreen(BuildContext context, String message) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(height: 16),
                Text(
                  'Unable to load your account',
                  style: AppTextStyles.storeTitle.copyWith(fontSize: 20),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: AppTextStyles.cardSubtitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  key: const ValueKey('startup_retry_button'),
                  onPressed: () {
                    context
                        .read<AccountBloc>()
                        .add(const CheckAuthStatusEvent());
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F3E99),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
