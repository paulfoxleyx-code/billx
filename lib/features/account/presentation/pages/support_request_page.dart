import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_state.dart';
import 'support_request_submitted_page.dart';

class SupportRequestPage extends StatefulWidget {
  const SupportRequestPage({super.key});

  @override
  State<SupportRequestPage> createState() => _SupportRequestPageState();
}

class _SupportRequestPageState extends State<SupportRequestPage> {
  late final TextEditingController _topicController;
  late final TextEditingController _emailController;
  late final TextEditingController _subjectController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _topicController = TextEditingController();
    _emailController = TextEditingController();
    _subjectController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _topicController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Support Request',
              subtitle: 'Tell us what you need help with',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: _buildContent(isDesktop: isDesktop, showHeader: false),
      ),
    );
  }

  Widget _buildContent({required bool isDesktop, bool showHeader = true}) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            _buildHeader(),
            const SizedBox(height: 28),
          ],
          _fieldLabel('Topic'),
          _field(_topicController, hintText: 'Billing & payments'),
          _fieldLabel('Reply email'),
          _field(_emailController, hintText: 'Enter your email address'),
          _fieldLabel('Subject'),
          _field(_subjectController, hintText: 'Enter a short summary'),
          _fieldLabel('Description'),
          _field(
            _descriptionController,
            hintText: 'Describe the issue and what you expected.',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submitRequest(),
          ),
          const SizedBox(height: 2),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Screenshot attachment selected'), behavior: SnackBarBehavior.floating),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
              ),
              child: Text('Attach screenshot', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
            ),
          ),
          const SizedBox(height: 18),
          _buildNotice(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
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
              Text('Support Request', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Tell us what you need help with', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _field(
    TextEditingController controller, {
    String? hintText,
    bool readOnly = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        canRequestFocus: !readOnly,
        mouseCursor: readOnly ? SystemMouseCursors.basic : null,
        textInputAction: textInputAction ?? (readOnly ? null : TextInputAction.next),
        onSubmitted: onSubmitted ?? (readOnly ? null : (_) => FocusScope.of(context).nextFocus()),
        maxLines: hintText?.contains('Describe') == true ? 2 : 1,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          focusedBorder: !readOnly
              ? OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                  borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                )
              : OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          disabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('Avoid including passwords, PINs or bank credentials in your message.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  void _submitRequest() {
    String email = _emailController.text.trim();
    if (email.isEmpty) {
      try {
        final accountState = context.read<AccountBloc>().state;
        if (accountState is AccountLoadedState) {
          email = accountState.profile.email;
        }
      } catch (_) {}
    }
    final topic = _topicController.text.trim();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SupportRequestSubmittedPage(
          email: email,
          topic: topic.isNotEmpty ? topic : 'Billing & payments',
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _submitRequest,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Submit Request', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white, fontSize: 16)),
        ),
      ),
    );
  }
}
