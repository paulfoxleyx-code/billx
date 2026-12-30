import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../billing/domain/entities/payment_transaction_record.dart';
import '../../../billing/presentation/pages/payment_details_page.dart';
import 'partially_paid_invoice_details_page.dart';

class PaymentReceivedPage extends StatelessWidget {
  final String invoiceNumber;
  final String clientName;
  final String? referenceId;
  final double amount;
  final String paymentMethod;
  final String paymentDate;
  final double invoiceTotal;
  final double receivedToDate;
  final double stillDue;

  const PaymentReceivedPage({
    super.key,
    required this.invoiceNumber,
    this.clientName = '',
    this.referenceId,
    this.amount = 0.0,
    this.paymentMethod = 'UPI',
    this.paymentDate = '',
    this.invoiceTotal = 0.0,
    this.receivedToDate = 0.0,
    this.stillDue = 0.0,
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
          ? const CommonAppBar(
              title: 'Payment Received',
              subtitle: 'Payment recorded successfully',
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
    final channel = classifyPaymentMethod(paymentMethod);
    final hasRef = referenceId != null && referenceId!.trim().isNotEmpty;
    final displayRef = hasRef ? referenceId!.trim() : 'Not provided';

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
          _buildSuccessCard(),
          const SizedBox(height: 22),
          Text('Receipt details', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 12),
          _detailRow('Payment mode', channel.detailedLabel),
          _detailRow('Method', paymentMethod),
          _detailRow('Date', paymentDate),
          _referenceRow(context, displayRef),
          _detailRow('Invoice total', _formatDecimal(invoiceTotal)),
          _detailRow('Received to date', _formatDecimal(receivedToDate)),
          _detailRow('Still due', _formatDecimal(stillDue)),
          if (hasRef) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('payment_received_track_btn'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PaymentDetailsPage(referenceId: displayRef),
                    ),
                  );
                },
                icon: const Icon(Icons.track_changes_rounded, size: 17),
                label: const Text('Track Payment Details'),
              ),
            ),
          ],
          const SizedBox(height: 10),
          _buildNotice(),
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
              Text('Payment Received', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Payment recorded successfully', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
      decoration: BoxDecoration(
        color: AppColors.statusPaidBg,
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.actionAmberLight,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(color: AppColors.actionAmber, shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
                Text('Received', style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(_formatWhole(amount), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 12),
          Text('Payment saved', style: AppTextStyles.cardTitle.copyWith(color: Colors.black, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Text(
            clientName.isNotEmpty ? '$invoiceNumber · $clientName' : invoiceNumber,
            style: AppTextStyles.cardTitle.copyWith(color: Colors.black, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }

  Widget _referenceRow(BuildContext context, String ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Reference ID',
              style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400),
            ),
          ),
          Flexible(
            child: InkWell(
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: ref));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Copied Reference ID: $ref'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      ref,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.copy_rounded,
                    size: 15,
                    color: AppColors.primaryBlue,
                  ),
                ],
              ),
            ),
          ),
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
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.statusPendingBg,
        borderRadius: AppDimensions.borderRadiusMedium,
      ),
      child: Text(
        'The invoice remains open until the remaining balance is received.',
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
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
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => PartiallyPaidInvoiceDetailsPage(
                      invoiceNumber: invoiceNumber,
                      clientName: clientName,
                      remainingBalance: stillDue,
                      invoiceTotal: invoiceTotal,
                      receivedAmount: receivedToDate,
                      paymentMethod: paymentMethod,
                      paymentDate: paymentDate,
                      receiptReference:
                          (referenceId != null && referenceId!.trim().isNotEmpty)
                              ? referenceId!.trim()
                              : '',
                    ),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('View Invoice', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Receipt shared'), behavior: SnackBarBehavior.floating),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Share Receipt', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
