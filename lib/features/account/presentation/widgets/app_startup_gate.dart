import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../dashboard/presentation/pages/main_navigation_shell.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../pages/welcome_page.dart';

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
  @override
  void initState() {
    super.initState();
    if (widget.isAuthenticated == null) {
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
          return const MainNavigationShell();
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
