import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../data/datasources/quotes_local_datasource.dart';
import '../../domain/entities/quote_data.dart';
import 'create_quote_page.dart';
import 'quote_preview_page.dart';

class QuoteGenerationPage extends StatefulWidget {
  final List<QuoteData>? initialQuotes;
  final QuotesDataSource? quotesDataSource;

  const QuoteGenerationPage({
    super.key,
    this.initialQuotes,
    this.quotesDataSource,
  });

  @override
  State<QuoteGenerationPage> createState() => _QuoteGenerationPageState();
}

class _QuoteGenerationPageState extends State<QuoteGenerationPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  late final List<QuoteData> _quotes = widget.initialQuotes != null
      ? List.from(widget.initialQuotes!)
      : [];

  QuotesDataSource? get _resolvedDataSource {
    if (widget.quotesDataSource != null) return widget.quotesDataSource;
    try {
      return InjectionContainer.quotesDataSource;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialQuotes == null) {
      _loadPersistedQuotes();
    }
  }

  Future<void> _loadPersistedQuotes() async {
    final ds = _resolvedDataSource;
    if (ds == null) return;
    try {
      final loaded = await ds.getQuotes();
      if (!mounted) return;
      setState(() {
        _quotes
          ..clear()
          ..addAll(loaded);
      });
    } catch (_) {}
  }

  Future<String> _previewNextNumber() async {
    final ds = _resolvedDataSource;
    if (ds == null) return 'QT-001';
    try {
      return await ds.previewNextQuoteNumber();
    } catch (_) {
      return 'QT-001';
    }
  }

  Future<QuoteData> _persistQuoteIfSupported(QuoteData draft) async {
    if (widget.initialQuotes != null) return draft;
    final ds = _resolvedDataSource;
    if (ds == null) return draft;
    try {
      return await ds.createQuote(draft, validUntil: draft.validUntilDate);
    } catch (_) {
      return draft;
    }
  }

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
    return TabletConstrainedBody.form(
      isDesktop: isDesktop,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [const SizedBox(height: 12), _buildContent()],
      ),
    );
  }

  Widget _buildContent() {
    final hasQuotes = _quotes.isNotEmpty;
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
        if (hasQuotes) ...[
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
        ],
        if (!hasQuotes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryBlueLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.request_quote_outlined,
                      size: 28,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'No quotes yet',
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Create your first quotation to get started',
                    style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else if (quotes.isEmpty)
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
              final nextNumber = widget.initialQuotes == null
                  ? await _previewNextNumber()
                  : 'QT-001';
              if (!mounted) return;
              final newQuote = await Navigator.of(context).push<QuoteData>(
                MaterialPageRoute(
                  builder: (_) => CreateQuotePage(nextQuoteNumber: nextNumber),
                ),
              );
              if (newQuote != null && mounted) {
                final savedQuote = await _persistQuoteIfSupported(newQuote);
                if (!mounted) return;
                setState(() {
                  _quotes.insert(0, savedQuote);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Quote ${savedQuote.number} saved to listing'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            icon: const Icon(Icons.add, size: 20, color: Colors.white),
            label: Text('New Quote', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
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
