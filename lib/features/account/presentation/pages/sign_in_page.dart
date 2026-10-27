import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/country_tax_config.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../bloc/sign_in/sign_in_bloc.dart';
import '../bloc/sign_in/sign_in_event.dart';
import '../bloc/sign_in/sign_in_state.dart';
import 'verify_otp_page.dart';

/// Screen displaying the Sign In view (Screen 18)
/// with country code selection and responsive support for Mobile, Tablet, and Desktop.
/// Adheres to Clean Architecture, BLoC state management, and SOLID principles.
class SignInPage extends StatefulWidget {
  final String initialPhoneNumber;
  final void Function(String phoneNumber)? onSendOtp;
  final SignInBloc? bloc;

  const SignInPage({
    super.key,
    this.initialPhoneNumber = '',
    this.onSendOtp,
    this.bloc,
  });

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  late final TextEditingController _phoneController;
  late final SignInBloc _signInBloc;
  late final bool _isInternalBloc;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: widget.initialPhoneNumber);

    if (widget.bloc != null) {
      _signInBloc = widget.bloc!;
      _isInternalBloc = false;
    } else {
      _signInBloc = InjectionContainer.createSignInBloc(
        initialPhoneNumber: widget.initialPhoneNumber,
      );
      _isInternalBloc = true;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    if (_isInternalBloc) {
      _signInBloc.close();
    }
    super.dispose();
  }

  String _resolveInitialISOCode(String phone) {
    final clean = phone.trim();
    if (clean.startsWith('+91')) return 'IN';
    if (clean.startsWith('+971')) return 'AE';
    if (clean.startsWith('+966')) return 'SA';
    if (clean.startsWith('+1')) return 'US';
    if (clean.startsWith('+44')) return 'GB';
    if (clean.startsWith('+61')) return 'AU';
    return 'IN';
  }

  void _submit(BuildContext context) {
    context.read<SignInBloc>().add(
      SignInSubmitted(phoneNumberOverride: _phoneController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _signInBloc,
      child: BlocConsumer<SignInBloc, SignInState>(
        listener: (context, state) {
          if (state.isFailure && state.errorMessage != null) {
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
                backgroundColor: const Color(0xFFDC2626),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          } else if (state.isSuccess) {
            final rawText = _phoneController.text.trim();
            final String targetPhone;
            if (rawText.startsWith('+')) {
              targetPhone = rawText;
            } else if (state.countryCode.isNotEmpty && rawText.isNotEmpty) {
              targetPhone = '${state.countryCode} $rawText';
            } else {
              targetPhone = state.completePhoneNumber;
            }

            // Save picked country to AccountBloc preferences so Step 4 inherits it automatically
            try {
              final matchedCountry = CountryTaxConfig.fromIsoOrPhone(
                state.countryISOCode,
                targetPhone,
              );
              final accountBloc = context.read<AccountBloc>();
              final accState = accountBloc.state;
              final curPrefs = (accState is AccountLoadedState)
                  ? accState.preferences
                  : const OnboardingPreferences();
              accountBloc.add(
                SavePreferencesEvent(
                  curPrefs.copyWith(country: matchedCountry.name),
                ),
              );
            } catch (_) {}

            if (widget.onSendOtp != null) {
              widget.onSendOtp!(targetPhone);
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => VerifyOtpPage(phoneNumber: targetPhone),
                ),
              );
            }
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

  Widget _buildMobileView(BuildContext context, SignInState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context, state),
    );
  }

  Widget _buildTabletView(BuildContext context, SignInState state) {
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

  Widget _buildDesktopView(BuildContext context, SignInState state) {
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

  Widget _buildMainColumn(BuildContext context, SignInState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 28),
        _buildHeadingSection(),
        const SizedBox(height: 24),
        _buildInputField(context, state),
        const SizedBox(height: 16),
        _buildFootnote(),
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
                'Sign In',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Welcome to SM BillX',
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
          'Sign in with your mobile',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'We will send a one-time code to verify your number.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildInputField(BuildContext context, SignInState state) {
    final hasError = state.errorMessage != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mobile number',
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
          child: IntlPhoneField(
            controller: _phoneController,
            initialCountryCode: _resolveInitialISOCode(
              widget.initialPhoneNumber,
            ),
            disableLengthCheck: true,
            showDropdownIcon: true,
            dropdownIconPosition: IconPosition.trailing,
            dropdownIcon: const Icon(
              Icons.arrow_drop_down,
              color: Color(0xFF64748B),
              size: 20,
            ),
            flagsButtonPadding: const EdgeInsets.only(left: 12, right: 4),
            dropdownTextStyle: AppTextStyles.cardTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E293B),
            ),
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1E293B),
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(context),
            onChanged: (phone) {
              context.read<SignInBloc>().add(
                SignInPhoneNumberChanged(
                  phoneNumber: phone.number,
                  countryCode: phone.countryCode,
                  countryISOCode: phone.countryISOCode,
                ),
              );
            },
            onCountryChanged: (country) {
              context.read<SignInBloc>().add(
                SignInCountryChanged(
                  countryCode: '+${country.dialCode}',
                  countryISOCode: country.code,
                ),
              );
            },
            decoration: InputDecoration(
              hintText: 'Enter mobile number',
              hintStyle: AppTextStyles.cardSubtitle.copyWith(
                color: const Color(0xFF94A3B8),
                fontSize: 15,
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

  Widget _buildFootnote() {
    return Text(
      'Your mobile number is used to access your business account.',
      style: AppTextStyles.cardSubtitle.copyWith(
        fontSize: 13,
        color: const Color(0xFF64748B),
        height: 1.4,
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, SignInState state) {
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
              onPressed: state.isLoading ? null : () => _submit(context),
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
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'Send OTP',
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
