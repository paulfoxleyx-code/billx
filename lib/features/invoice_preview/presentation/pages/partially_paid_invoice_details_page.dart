import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import 'remaining_payment_page.dart';
import 'send_reminder_page.dart';

class PartiallyPaidItemSummary {
  final String name;
  final String subtitle;
  final double amount;

  const PartiallyPaidItemSummary({
    required this.name,
    this.subtitle = '',
    required this.amount,
  });
}

class PartiallyPaidInvoiceDetailsPage extends StatelessWidget {
  final String invoiceNumber;
  final String clientName;
  final double remainingBalance;
  final double invoiceTotal;
  final double receivedAmount;
  final String dueDate;
  final String paymentMethod;
  final String paymentDate;
  final String receiptReference;
  final List<PartiallyPaidItemSummary> items;

  const PartiallyPaidInvoiceDetailsPage({
    super.key,
    required this.invoiceNumber,
    this.clientName = '',
    this.remainingBalance = 0.0,
    this.invoiceTotal = 0.0,
    this.receivedAmount = 0.0,
    this.dueDate = '',
    this.paymentMethod = 'UPI',
    this.paymentDate = '',
    this.receiptReference = '',
    this.items = const [],
  });

  static String _formatWhole(double value) {
    final intVal = value.round().toString();
    if (intVal.length <= 3) return '₹$intVal';
    final lastThree = intVal.substring(intVal.length - 3);
    final rest = intVal.substring(0, intVal.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree';
  }

  static String _formatDecimal(double value) {
    final intPart = value.floor();
    final dec = (value - intPart).toStringAsFixed(2).substring(1);
    final intStr = intPart.toString();
    if (intStr.length <= 3) return '₹$intStr$dec';
    final lastThree = intStr.substring(intStr.length - 3);
    final rest = intStr.substring(0, intStr.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree$dec';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Invoice Details',
              subtitle: '$invoiceNumber · Updated balance',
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
          Text(_formatWhole(remainingBalance), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Remaining balance', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 18),
          _buildStatusChip(),
          if (clientName.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(clientName, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
          ],
          if (dueDate.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Due on $dueDate', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          ],
          const SizedBox(height: 14),
          _detailRow('Invoice total', _formatDecimal(invoiceTotal)),
          _detailRow('Payment received', _formatDecimal(receivedAmount)),
          const Divider(color: AppColors.cardBorder, height: 18),
          Text('Payment history', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 20),
          _buildPaymentHistory(),
          if (items.isNotEmpty) ...[
            const Divider(color: AppColors.cardBorder, height: 34),
            Text('Items', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
            const SizedBox(height: 22),
            ...items.map(_buildItem),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SendReminderPage(
                    invoiceNumber: invoiceNumber,
                    clientName: clientName.isNotEmpty ? clientName : 'Client',
                    amount: _formatWhole(remainingBalance),
                    dueDate: dueDate,
                  ),
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
              ),
              child: Text('Send reminder', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
            ),
          ),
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
              Text('Invoice Details', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('$invoiceNumber · Updated balance', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text('Part paid', style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400))),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildPaymentHistory() {
    if (receivedAmount <= 0) {
      return Text(
        'No payments recorded yet.',
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
      );
    }
    final metaParts = <String>[
      if (paymentDate.isNotEmpty) paymentDate,
      if (receiptReference.isNotEmpty) 'Ref $receiptReference',
    ];
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$paymentMethod payment', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
              if (metaParts.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(metaParts.join(' · '), style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
              ],
            ],
          ),
        ),
        Text(_formatWhole(receivedAmount), style: AppTextStyles.cardTitle.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        const Icon(Icons.chevron_right, size: 22),
      ],
    );
  }

  Widget _buildItem(PartiallyPaidItemSummary item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                if (item.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(item.subtitle, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
                ],
              ],
            ),
          ),
          Text(_formatWhole(item.amount), style: AppTextStyles.cardTitle.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invoice shared'), behavior: SnackBarBehavior.floating),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Share', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RemainingPaymentPage(
                      invoiceNumber: invoiceNumber,
                      clientName: clientName,
                      amount: remainingBalance,
                      previouslyReceived: receivedAmount,
                    ),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Record Payment', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
