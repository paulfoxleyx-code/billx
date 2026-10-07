import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import 'share_document_page.dart';

class SendReminderPage extends StatefulWidget {
  final String invoiceNumber;

  const SendReminderPage({
    super.key,
    required this.invoiceNumber,
  });

  @override
  State<SendReminderPage> createState() => _SendReminderPageState();
}

class _SendReminderPageState extends State<SendReminderPage> {
  bool _attachInvoice = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false),
          tablet: (context) => _buildContent(context, isDesktop: false),
          desktop: (context) => _buildContent(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 28),
          Text('₹2,150', style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Payment due · 24 Sep 2026', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 22),
          Text('To', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          _field('Rahul Menon · +91 98470 12345'),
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

    if (isDesktop) {
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: content));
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
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text(
        'Hello Rahul, a payment of ₹2,150 for invoice ${widget.invoiceNumber} from Ananya Stores is due on 24 Sep 2026. Please contact us if you have already paid. Thank you.',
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
