import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../invoice_preview/presentation/pages/discounted_invoice_preview_page.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_state.dart';
import '../../../account/presentation/pages/account_page.dart';
import 'add_products_page.dart';
import 'bill_discount_page.dart';

class DiscountedBillItem {
  final String name;
  final String subtitle;
  final double amount;

  const DiscountedBillItem({
    required this.name,
    required this.subtitle,
    required this.amount,
  });
}

/// Screen displaying a discounted bill (INV-2026-049 · Kavya Traders)
/// with full responsive support for Mobile, Tablet, and Desktop.
class DiscountedBillPage extends StatelessWidget {
  final String invoiceNumber;
  final String customerName;
  final double subtotal;
  final double discountPercentage;
  final double gstPercentage;

  const DiscountedBillPage({
    super.key,
    this.invoiceNumber = 'INV-2026-049',
    this.customerName = 'Kavya Traders',
    this.subtotal = 3000.0,
    this.discountPercentage = 10.0,
    this.gstPercentage = 18.0,
  });

  static const List<DiscountedBillItem> defaultItems = [
    DiscountedBillItem(
      name: 'A4 Copier Paper',
      subtitle: '5 packs × ₹400',
      amount: 2000.0,
    ),
    DiscountedBillItem(
      name: 'Ballpoint Pens',
      subtitle: '10 boxes × ₹100',
      amount: 1000.0,
    ),
  ];

  double get discountAmount => subtotal * (discountPercentage / 100);
  double get taxableSubtotal => subtotal - discountAmount;
  double get gstAmount => taxableSubtotal * (gstPercentage / 100);
  double get totalPayable => taxableSubtotal + gstAmount;

  static String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2);
    return '₹${formatted.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';
  }

  static String _formatTotal(double value) {
    final intAmount = value.toInt();
    final str = intAmount.toString();
    if (str.length <= 3) return '₹$str';

    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobileView(context),
          tablet: (context) => _buildTabletView(context),
          desktop: (context) => _buildDesktopView(context),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 640,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildDesktopView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 780,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildMainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 24),
        _buildCustomerHeader(),
        const SizedBox(height: 16),
        _buildItemsList(context),
        const SizedBox(height: 18),
        _buildAddItemButton(context),
        const SizedBox(height: 24),
        _buildSummaryBreakdown(),
        const SizedBox(height: 24),
        _buildTotalSection(),
        const SizedBox(height: 18),
        _buildEditDiscountButton(context),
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
                'Discounted Bill',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$invoiceNumber · Discount applied',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AccountPage()),
            );
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.avatarBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text('AV', style: AppTextStyles.avatarText),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerHeader() {
    return Text(
      'Bill to · $customerName',
      style: AppTextStyles.sectionHeaderTitle.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildItemsList(BuildContext context) {
    return Column(
      children: defaultItems.map((item) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.subtitle,
                          style: AppTextStyles.cardSubtitle.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${item.amount.toInt().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}',
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFF1F5F9),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildAddItemButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MultiBlocProvider(
                providers: [
                  if (_hasQuickBillBloc(context))
                    BlocProvider.value(value: context.read<QuickBillBloc>()),
                  if (_hasProductsBloc(context))
                    BlocProvider.value(value: context.read<ProductsBloc>()),
                ],
                child: const AddProductsPage(),
              ),
            ),
          );
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF0F3E99),
          side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add, size: 18),
            const SizedBox(width: 6),
            Text(
              'Add item',
              style: AppTextStyles.actionButtonText.copyWith(
                color: const Color(0xFF0F3E99),
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasQuickBillBloc(BuildContext context) {
    try {
      context.read<QuickBillBloc>();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _hasProductsBloc(BuildContext context) {
    try {
      context.read<ProductsBloc>();
      return true;
    } catch (_) {
      return false;
    }
  }

  Widget _buildSummaryBreakdown() {
    final discountLabel = 'Discount · ${discountPercentage.toInt()}%';
    final gstLabel = 'GST · ${gstPercentage.toInt()}%';

    return Column(
      children: [
        _summaryRow('Subtotal', _formatCurrency(subtotal)),
        const SizedBox(height: 12),
        _summaryRow(discountLabel, '- ${_formatCurrency(discountAmount)}'),
        const SizedBox(height: 12),
        _summaryRow(gstLabel, _formatCurrency(gstAmount)),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildTotalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatTotal(totalPayable),
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Total payable',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildEditDiscountButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: () {
          QuickBillDraft draft;
          try {
            final state = context.read<QuickBillBloc>().state;
            draft = state is QuickBillLoadedState
                ? state.draft
                : QuickBillDraft(
                    invoiceNumber: invoiceNumber,
                    date: DateTime.now(),
                    customer: CustomerSelection(
                      id: 'cust_1',
                      name: customerName,
                      description: 'Regular Customer',
                      isWalkIn: false,
                    ),
                    products: const [],
                    paymentMethod: PaymentMethodType.cash,
                  );
          } catch (_) {
            draft = QuickBillDraft(
              invoiceNumber: invoiceNumber,
              date: DateTime.now(),
              customer: CustomerSelection(
                id: 'cust_1',
                name: customerName,
                description: 'Regular Customer',
                isWalkIn: false,
              ),
              products: const [],
              paymentMethod: PaymentMethodType.cash,
            );
          }

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BillDiscountPage(draft: draft),
            ),
          );
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF0F3E99),
          side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        child: Text(
          'Edit discount',
          style: AppTextStyles.actionButtonText.copyWith(
            color: const Color(0xFF0F3E99),
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DiscountedInvoicePreviewPage(
                          invoiceNumber: invoiceNumber,
                          customerName: customerName,
                          subtotal: subtotal,
                          discountPercentage: discountPercentage,
                          gstPercentage: gstPercentage,
                        ),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F3E99),
                    side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    'Preview',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: const Color(0xFF0F3E99),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Bill saved and shared successfully!'),
                          backgroundColor: AppColors.primaryBlue,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    'Save & Share',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
