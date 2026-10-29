import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/quote_data.dart';
import 'create_quote_page.dart';
import 'quote_preview_page.dart';

class QuoteGenerationPage extends StatefulWidget {
  const QuoteGenerationPage({super.key});

  @override
  State<QuoteGenerationPage> createState() => _QuoteGenerationPageState();
}

class _QuoteGenerationPageState extends State<QuoteGenerationPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  final List<QuoteData> _quotes = [
    const QuoteData(
      client: 'Kavya Traders',
      number: 'QT-2026-014',
      validity: '24 Sep',
      amount: '₹3,540',
      status: 'Sent',
      totalValue: 3540.0,
      items: [
        QuotedItem(name: 'A4 Copier Paper', quantity: 5, unit: 'packs', unitPrice: 400),
        QuotedItem(name: 'Ballpoint Pens', quantity: 10, unit: 'boxes', unitPrice: 100),
      ],
    ),
    const QuoteData(
      client: 'City Mart',
      number: 'QT-2026-013',
      validity: '22 Sep',
      amount: '₹18,000',
      status: 'Draft',
      totalValue: 18000.0,
      items: [
        QuotedItem(name: 'Executive Office Chairs', quantity: 3, unit: 'units', unitPrice: 6000),
      ],
    ),
    const QuoteData(
      client: 'Meera Stores',
      number: 'QT-2026-012',
      validity: '20 Sep',
      amount: '₹7,110',
      status: 'Accepted',
      totalValue: 7110.0,
      items: [
        QuotedItem(name: 'Thermal Receipt Rolls', quantity: 50, unit: 'rolls', unitPrice: 120),
      ],
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<QuoteData> get _filteredQuotes {
    final query = _query.toLowerCase().trim();
    if (query.isEmpty) return _quotes;
    return _quotes.where((quote) {
      return quote.client.toLowerCase().contains(query) ||
          quote.number.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'Quote Generation',
        subtitle: 'Create, share & convert quotations',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
    );
  }

  Widget _buildMobile() {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [const SizedBox(height: 12), _buildContent()],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [const SizedBox(height: 12), _buildContent()],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final quotes = _filteredQuotes;
    final totalOpenValue = _quotes.fold<double>(0.0, (acc, q) => acc + q.totalValue);
    final count = _quotes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '₹${NumberFormat('#,##,###').format(totalOpenValue.toInt())}',
          style: AppTextStyles.storeTitle.copyWith(fontSize: 34, letterSpacing: -0.8),
        ),
        const SizedBox(height: 2),
        Text('Open quote value · $count quotations', style: AppTextStyles.cardSubtitle),
        const SizedBox(height: 22),
        Text('Search quotations', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 7),
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (value) => setState(() => _query = value),
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Search client or quote number',
            hintStyle: AppTextStyles.cardSubtitle,
            suffixIcon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textPrimary),
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          ),
        ),
        const SizedBox(height: 18),
        if (quotes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(child: Text('No quotations found', style: AppTextStyles.cardSubtitle)),
          )
        else
          ...quotes.map(_buildQuoteRow),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: () async {
              final newQuote = await Navigator.of(context).push<QuoteData>(
                MaterialPageRoute(
                  builder: (_) => const CreateQuotePage(),
                ),
              );
              if (newQuote != null && mounted) {
                setState(() {
                  _quotes.insert(0, newQuote);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Quote ${newQuote.number} saved to listing'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            icon: const Icon(Icons.add, size: 20),
            label: Text('New Quote', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueLight,
              foregroundColor: AppColors.primaryBlue,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteRow(QuoteData quote) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QuotePreviewPage(quote: quote),
        ),
      ),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quote.client, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('${quote.number} · Valid until ${quote.validity}', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12)),
                    ],
                  ),
                ),
                Text(quote.amount, style: AppTextStyles.billAmount.copyWith(fontSize: 19)),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: 12),
            _statusChip(quote.status),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final isAccepted = status == 'Accepted';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isAccepted ? AppColors.searchBarBg : AppColors.primaryBlueLight,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isAccepted ? AppColors.textPrimary : AppColors.primaryBlue,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(status, style: AppTextStyles.pillBadgeText.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
