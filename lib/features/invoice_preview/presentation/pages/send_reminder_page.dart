import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import 'share_document_page.dart';

class SendReminderPage extends StatefulWidget {
  final String invoiceNumber;
  final String clientName;
  final String clientPhone;
  final String amount;
  final String dueDate;
  final String? storeName;

  const SendReminderPage({
    super.key,
    required this.invoiceNumber,
    this.clientName = 'Client',
    this.clientPhone = '',
    this.amount = '₹2,150',
    this.dueDate = '24 Sep 2026',
    this.storeName,
  });

  @override
  State<SendReminderPage> createState() => _SendReminderPageState();
}

class _SendReminderPageState extends State<SendReminderPage> {
  bool _attachInvoice = true;

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Send Reminder',
              subtitle: 'Review before sharing',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(context, isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(context, isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, required bool isMobile}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        isMobile ? 18 : 24,
        isDesktop ? 32 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(context),
            const SizedBox(height: 28),
          ],
          Text(widget.amount, style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text(widget.dueDate.isNotEmpty ? 'Payment due · ${widget.dueDate}' : 'Payment due', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 22),
          Text('To', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          _field(widget.clientPhone.isNotEmpty ? '${widget.clientName} · ${widget.clientPhone}' : widget.clientName),
          const SizedBox(height: 20),
          Text('Message preview', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 18),
          _messagePreview(),
          const SizedBox(height: 24),
          _buildAttachmentRow(),
          const Divider(color: AppColors.cardBorder, height: 28),
          Text('Share using', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          _field('Choose WhatsApp, email or another app'),
          const SizedBox(height: 20),
          _buildHint(),
        ],
      ),
    );

    if (!isMobile) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
          child: content,
        ),
      );
    }
    return content;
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
              Text('Send Reminder', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Review before sharing', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text(text, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
    );
  }

  Widget _messagePreview() {
    String resolvedStoreName = widget.storeName ?? '';
    if (resolvedStoreName.isEmpty) {
      try {
        final state = context.read<AccountBloc>().state;
        if (state is AccountLoadedState && state.profile.storeName.isNotEmpty) {
          resolvedStoreName = state.profile.storeName;
        }
      } catch (_) {}
    }
    final fromStore = resolvedStoreName.isNotEmpty ? ' from $resolvedStoreName' : '';
    final dueStr = widget.dueDate.isNotEmpty ? ' is due on ${widget.dueDate}' : ' is due';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text(
        'Hello ${widget.clientName}, a payment of ${widget.amount} for invoice ${widget.invoiceNumber}$fromStore$dueStr. Please contact us if you have already paid. Thank you.',
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13, height: 1.45),
      ),
    );
  }

  Widget _buildAttachmentRow() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Attach invoice PDF', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text('Include a copy of the invoice', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
            ],
          ),
        ),
        Switch.adaptive(
          value: _attachInvoice,
          activeThumbColor: AppColors.primaryBlue,
          onChanged: (value) => setState(() => _attachInvoice = value),
        ),
      ],
    );
  }

  Widget _buildHint() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text(
        'You can edit the message in your sharing app before sending.',
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ShareDocumentPage(invoiceNumber: widget.invoiceNumber),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueLight,
              foregroundColor: AppColors.primaryBlueDark,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Share Reminder', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlueDark)),
          ),
        ),
      ),
    );
  }
}
