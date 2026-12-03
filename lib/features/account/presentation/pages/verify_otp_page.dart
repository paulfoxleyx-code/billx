import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/auth_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/verify_otp/verify_otp_bloc.dart';
import '../bloc/verify_otp/verify_otp_event.dart';
import '../bloc/verify_otp/verify_otp_state.dart';
import '../utils/onboarding_navigator.dart';
import '../../../dashboard/presentation/pages/main_navigation_shell.dart';

/// Screen displaying the Verify OTP view (Screen 19)
/// with full responsive support for Mobile, Tablet, and Desktop.
/// Adheres to Clean Architecture, BLoC state management, and SOLID principles.
class VerifyOtpPage extends StatefulWidget {
  final String phoneNumber;
  final String? selectedCountry;
  final String initialCode;
  final void Function(String code)? onVerify;
  final VoidCallback? onChangeMobileNumber;
  final VoidCallback? onResendOtp;
  final int initialCountdownSeconds;
  final WidgetBuilder? nextScreenBuilder;
  final VerifyOtpBloc? bloc;

  const VerifyOtpPage({
    super.key,
    this.phoneNumber = '',
    this.selectedCountry,
    this.initialCode = '',
    this.onVerify,
    this.onChangeMobileNumber,
    this.onResendOtp,
    this.initialCountdownSeconds = 30,
    this.nextScreenBuilder,
    this.bloc,
  });

  @override
  State<VerifyOtpPage> createState() => _VerifyOtpPageState();
}

class _VerifyOtpPageState extends State<VerifyOtpPage> {
  late final TextEditingController _codeController;
  late final VerifyOtpBloc _verifyOtpBloc;
  late final bool _isInternalBloc;
  Timer? _countdownTimer;
  late int _secondsRemaining;

  @override
  void initState() {
    super.initState();
    final resolvedInitialCode = widget.initialCode.isNotEmpty
        ? widget.initialCode
        : (AuthConfig.isDemoAuthEnabled ? '123456' : '');
    _codeController = TextEditingController(text: resolvedInitialCode);
    _secondsRemaining = widget.initialCountdownSeconds;
    _startCountdownTimer();

    if (widget.bloc != null) {
      _verifyOtpBloc = widget.bloc!;
      _isInternalBloc = false;
    } else {
      _verifyOtpBloc = InjectionContainer.createVerifyOtpBloc(
        phoneNumber: widget.phoneNumber,
        initialCode: resolvedInitialCode,
      );
      _isInternalBloc = true;
    }
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _handleResendOtp() {
    setState(() {
      _secondsRemaining = widget.initialCountdownSeconds > 0
          ? widget.initialCountdownSeconds
          : 30;
    });
    _startCountdownTimer();

    _verifyOtpBloc.add(const VerifyOtpResendRequested());

    if (widget.onResendOtp != null) {
      widget.onResendOtp!();
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.phoneNumber.isNotEmpty
                    ? 'New OTP code sent to ${widget.phoneNumber}'
                    : 'New OTP code sent to your mobile number',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F3E99),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _codeController.dispose();
    if (_isInternalBloc) {
      _verifyOtpBloc.close();
    }
    super.dispose();
  }

  void _verify(BuildContext context) {
    _verifyOtpBloc.add(
      VerifyOtpSubmitted(
        codeOverride: _codeController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _verifyOtpBloc,
      child: BlocConsumer<VerifyOtpBloc, VerifyOtpState>(
        listener: (context, state) async {
          if (state.isSuccess) {
            final message = state.successMessage ?? 'Login successful';
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFF10B981),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                duration: const Duration(seconds: 2),
              ),
            );

            final code = state.otpCode.isNotEmpty
                ? state.otpCode
                : _codeController.text;

            if (widget.onVerify != null) {
              widget.onVerify!(code);
              return;
            }

            if (widget.nextScreenBuilder != null) {
              try {
                await InjectionContainer.preferencesLocalDataSource
                    .setAuthenticated(true);
                await InjectionContainer.preferencesLocalDataSource
                    .setOnboardingStep(OnboardingStep.businessType);
              } catch (_) {}
              if (!context.mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: widget.nextScreenBuilder!,
                ),
              );
              return;
            }

            final target =
                await OnboardingNavigator.completeAuthenticatedSignIn(
              context: context,
              verifiedPhoneNumber: widget.phoneNumber,
              selectedCountry: widget.selectedCountry,
            );
            if (!context.mounted) return;
            if (target is MainNavigationShell) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => target),
                (route) => false,
              );
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => target),
              );
            }
          } else if (state.isFailure && state.errorMessage != null) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.errorMessage!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        },
        builder: (context, state) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: ResponsiveLayout(
                mobile: (context) => _buildMobileView(context, state),
                tablet: (context) => _buildTabletView(context, state),
                desktop: (context) => _buildDesktopView(context, state),
              ),
            ),
            bottomNavigationBar: _buildBottomBar(context, state),
          );
        },
      ),
    );
  }

  Widget _buildMobileView(BuildContext context, VerifyOtpState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context, state),
    );
  }

  Widget _buildTabletView(BuildContext context, VerifyOtpState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 580,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context, state),
        ),
      ),
    );
  }

  Widget _buildDesktopView(BuildContext context, VerifyOtpState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 680,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context, state),
        ),
      ),
    );
  }

  Widget _buildMainColumn(BuildContext context, VerifyOtpState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 22),
        _buildHeadingSection(),
        const SizedBox(height: 20),
        _buildInputField(context, state),
        const SizedBox(height: 16),
        _buildResendTimer(),
        const SizedBox(height: 16),
        _buildChangeMobileButton(context),
        const SizedBox(height: 18),
        _buildSecurityNote(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Verify OTP',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Verify your mobile number',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeadingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter the 6-digit code',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.phoneNumber.isNotEmpty
              ? 'Sent to ${widget.phoneNumber}'
              : 'Sent to your mobile number',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildInputField(BuildContext context, VerifyOtpState state) {
    final hasError = state.errorMessage != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Verification code',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError ? const Color(0xFFDC2626) : Colors.transparent,
              width: hasError ? 1.5 : 1.0,
            ),
          ),
          child: TextField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _verify(context),
            onChanged: (val) {
              context.read<VerifyOtpBloc>().add(VerifyOtpCodeChanged(val));
            },
            obscureText: true,
            obscuringCharacter: '•',
            maxLength: 6,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 10.0,
              color: Color(0xFF1E293B),
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Enter 6-digit code',
              hintStyle: AppTextStyles.cardSubtitle.copyWith(
                color: const Color(0xFF94A3B8),
                fontSize: 15,
                letterSpacing: 0,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (AuthConfig.isDemoAuthEnabled) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.info_outline, size: 14, color: Color(0xFF2563EB)),
                  SizedBox(width: 6),
                  Text(
                    'Demo OTP pre-filled: 123456',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E40AF),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (AuthConfig.shouldDisableOtpVerification) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCA5A5), width: 1),
            ),
            child: const Text(
              'OTP verification is disabled in offline release builds without a backend.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB91C1C),
              ),
            ),
          ),
        ],
        if (hasError) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.error_outline,
                size: 15,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  state.errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildResendTimer() {
    if (_secondsRemaining > 0) {
      final minutes = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
      final seconds = (_secondsRemaining % 60).toString().padLeft(2, '0');
      return Text(
        'Resend code in $minutes:$seconds',
        style: AppTextStyles.cardSubtitle.copyWith(
          fontSize: 14,
          color: const Color(0xFF64748B),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: _handleResendOtp,
        icon: const Icon(
          Icons.refresh_rounded,
          size: 16,
          color: Color(0xFF0F3E99),
        ),
        label: const Text(
          'Resend OTP',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F3E99),
          ),
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          backgroundColor: const Color(0xFFEFF6FF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFBFDBFE)),
          ),
        ),
      ),
    );
  }

  Widget _buildChangeMobileButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: widget.onChangeMobileNumber ??
            () => Navigator.of(context).maybePop(),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF0F3E99),
          side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: Text(
          'Change mobile number',
          style: AppTextStyles.actionButtonText.copyWith(
            color: const Color(0xFF0F3E99),
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildSecurityNote() {
    return Text(
      'Never share this code with anyone, including support.',
      style: AppTextStyles.cardSubtitle.copyWith(
        fontSize: 13,
        color: const Color(0xFF64748B),
        height: 1.4,
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, VerifyOtpState state) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: context.isDesktop ? 700 : 580,
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed:
                  (state.isLoading || AuthConfig.shouldDisableOtpVerification)
                      ? null
                      : () => _verify(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: state.isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'Verify & Continue',
                      style: AppTextStyles.actionButtonText.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
