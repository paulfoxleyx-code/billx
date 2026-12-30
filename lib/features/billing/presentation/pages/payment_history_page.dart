import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities/payment_transaction_record.dart';
import '../../domain/repositories/payment_history_repository.dart';
import 'payment_details_page.dart';

/// Complete Payment History & Reference ID Tracking workspace.
/// Users can inspect all payments, filter Online vs Offline channels, search by
/// invoice/customer/product, and directly track any payment by its Reference ID.
class PaymentHistoryPage extends StatefulWidget {
  final String? initialReferenceQuery;
  final PaymentChannel? initialChannelFilter;
  final PaymentHistoryRepository? repository;

  const PaymentHistoryPage({
    super.key,
    this.initialReferenceQuery,
    this.initialChannelFilter,
    this.repository,
  });

  @override
  State<PaymentHistoryPage> createState() => _PaymentHistoryPageState();
}

class _PaymentHistoryPageState extends State<PaymentHistoryPage> {
  final TextEditingController _searchController = TextEditingController();
  List<PaymentTransactionRecord> _allPayments = const [];
  PaymentChannel? _selectedChannel;
  String? _selectedMethod;
  bool _isLoading = true;
  String? _lookupMessage;

  PaymentHistoryRepository get _repo =>
      widget.repository ?? InjectionContainer.paymentHistoryRepository;

  @override
  void initState() {
    super.initState();
    _selectedChannel = widget.initialChannelFilter;
    if (widget.initialReferenceQuery != null &&
        widget.initialReferenceQuery!.trim().isNotEmpty) {
      _searchController.text = widget.initialReferenceQuery!.trim();
    }
    _loadPayments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPayments() async {
    setState(() => _isLoading = true);
    final items = await _repo.getAllPayments();
    if (!mounted) return;
    setState(() {
      _allPayments = items;
      _isLoading = false;
    });
  }

  List<PaymentTransactionRecord> get _filteredPayments {
    final q = _searchController.text.trim();
    return _allPayments.where((p) {
      if (_selectedChannel != null && p.channel != _selectedChannel) {
        return false;
      }
      if (_selectedMethod != null &&
          p.method.toUpperCase() != _selectedMethod!.toUpperCase()) {
        return false;
      }
      if (q.isNotEmpty && !p.matchesQuery(q)) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<void> _trackByReferenceId() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _lookupMessage = 'Enter a Reference ID (e.g. PAY-ONL-...) to track.';
      });
      return;
    }

    final match = await _repo.findByReferenceId(query);
    if (!mounted) return;
    if (match == null) {
      setState(() {
        _lookupMessage = 'No payment found for Reference ID "$query".';
      });
      return;
    }

    setState(() => _lookupMessage = null);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentDetailsPage(
          payment: match,
          repository: _repo,
        ),
      ),
    );
    _loadPayments();
  }

  Future<void> _openPaymentDetails(PaymentTransactionRecord record) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentDetailsPage(
          payment: record,
          repository: _repo,
        ),
      ),
    );
    _loadPayments();
  }

  Future<void> _copyReference(String refId) async {
    await Clipboard.setData(ClipboardData(text: refId));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied Reference ID: $refId'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPayments;
    final onlineRecords = _allPayments
        .where((p) => p.channel == PaymentChannel.online)
        .toList(growable: false);
    final offlineRecords = _allPayments
        .where((p) => p.channel == PaymentChannel.offline)
        .toList(growable: false);
    final onlineTotal =
        onlineRecords.fold<double>(0.0, (s, p) => s + p.amount);
    final offlineTotal =
        offlineRecords.fold<double>(0.0, (s, p) => s + p.amount);
    final currencySymbol = _allPayments.isNotEmpty
        ? Money.symbolFor(_allPayments.first.currency)
        : '₹';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Payment History',
              style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 18),
            ),
            Text(
              'Track any payment by Reference ID',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.cardBorder),
        ),
      ),
      body: ResponsiveLayout(
        mobile: (ctx) => _buildBody(
          ctx,
          filtered: filtered,
          onlineCount: onlineRecords.length,
          onlineTotal: onlineTotal,
          offlineCount: offlineRecords.length,
          offlineTotal: offlineTotal,
          symbol: currencySymbol,
          padding: AppDimensions.screenPaddingMobile,
        ),
        tablet: (ctx) => ResponsiveScaler.centeredContainer(
          context: ctx,
          maxWidth: 820,
          child: _buildBody(
            ctx,
            filtered: filtered,
            onlineCount: onlineRecords.length,
            onlineTotal: onlineTotal,
            offlineCount: offlineRecords.length,
            offlineTotal: offlineTotal,
            symbol: currencySymbol,
            padding: AppDimensions.screenPaddingTablet,
          ),
        ),
        desktop: (ctx) => ResponsiveScaler.centeredContainer(
          context: ctx,
          maxWidth: 960,
          child: _buildBody(
            ctx,
            filtered: filtered,
            onlineCount: onlineRecords.length,
            onlineTotal: onlineTotal,
            offlineCount: offlineRecords.length,
            offlineTotal: offlineTotal,
            symbol: currencySymbol,
            padding: AppDimensions.screenPaddingDesktop,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required List<PaymentTransactionRecord> filtered,
    required int onlineCount,
    required double onlineTotal,
    required int offlineCount,
    required double offlineTotal,
    required String symbol,
    required EdgeInsets padding,
  }) {
    return RefreshIndicator(
      onRefresh: _loadPayments,
      child: ListView(
        padding: padding,
        children: [
          _buildReferenceTrackerCard(),
          const SizedBox(height: 14),
          _buildChannelSummaryRow(
            onlineCount: onlineCount,
            onlineTotal: onlineTotal,
            offlineCount: offlineCount,
            offlineTotal: offlineTotal,
            symbol: symbol,
          ),
          const SizedBox(height: 14),
          _buildFilterChips(),
          const SizedBox(height: 14),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filtered.isEmpty)
            _buildEmptyState()
          else
            for (final record in filtered) ...[
              _PaymentHistoryCard(
                record: record,
                onTap: () => _openPaymentDetails(record),
                onCopyRef: () => _copyReference(record.referenceId),
              ),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildReferenceTrackerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Track by Reference ID',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Search by Reference ID, invoice number, customer, or purchased product',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('payment_tracker_ref_input'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() => _lookupMessage = null),
                  onSubmitted: (_) => _trackByReferenceId(),
                  decoration: InputDecoration(
                    hintText: 'Reference ID (PAY-ONL-...) / invoice / product',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _lookupMessage = null);
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.searchBarBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                key: const ValueKey('payment_tracker_lookup_btn'),
                onPressed: _trackByReferenceId,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: AppColors.textWhite,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusMedium,
                  ),
                ),
                child: const Text('Track ID'),
              ),
            ],
          ),
          if (_lookupMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _lookupMessage!,
              style: AppTextStyles.cardSubtitle.copyWith(
                color: AppColors.statusOverdueText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChannelSummaryRow({
    required int onlineCount,
    required double onlineTotal,
    required int offlineCount,
    required double offlineTotal,
    required String symbol,
  }) {
    return Row(
      children: [
        Expanded(
          child: _SummaryMiniCard(
            title: 'Online Payments',
            countLabel: '$onlineCount txns',
            amountLabel: '$symbol${onlineTotal.toStringAsFixed(0)}',
            icon: Icons.wifi_tethering_rounded,
            accentColor: const Color(0xFF1D4ED8),
            bgColor: const Color(0xFFDBEAFE),
            selected: _selectedChannel == PaymentChannel.online,
            onTap: () {
              setState(() {
                _selectedChannel = _selectedChannel == PaymentChannel.online
                    ? null
                    : PaymentChannel.online;
              });
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryMiniCard(
            title: 'Offline Payments',
            countLabel: '$offlineCount txns',
            amountLabel: '$symbol${offlineTotal.toStringAsFixed(0)}',
            icon: Icons.point_of_sale_rounded,
            accentColor: const Color(0xFF047857),
            bgColor: const Color(0xFFD1FAE5),
            selected: _selectedChannel == PaymentChannel.offline,
            onTap: () {
              setState(() {
                _selectedChannel = _selectedChannel == PaymentChannel.offline
                    ? null
                    : PaymentChannel.offline;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    final availableMethods = _allPayments
        .map((p) => p.method.toUpperCase())
        .toSet()
        .toList()
      ..sort();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _ChannelChip(
            key: const ValueKey('payment_filter_all'),
            label: 'All (${_allPayments.length})',
            selected: _selectedChannel == null && _selectedMethod == null,
            onTap: () {
              setState(() {
                _selectedChannel = null;
                _selectedMethod = null;
              });
            },
          ),
          const SizedBox(width: 8),
          _ChannelChip(
            key: const ValueKey('payment_filter_online'),
            label: 'Online',
            selected: _selectedChannel == PaymentChannel.online,
            onTap: () {
              setState(() {
                _selectedChannel = _selectedChannel == PaymentChannel.online
                    ? null
                    : PaymentChannel.online;
              });
            },
          ),
          const SizedBox(width: 8),
          _ChannelChip(
            key: const ValueKey('payment_filter_offline'),
            label: 'Offline',
            selected: _selectedChannel == PaymentChannel.offline,
            onTap: () {
              setState(() {
                _selectedChannel = _selectedChannel == PaymentChannel.offline
                    ? null
                    : PaymentChannel.offline;
              });
            },
          ),
          for (final method in availableMethods) ...[
            const SizedBox(width: 8),
            _ChannelChip(
              label: formatPaymentMethodLabel(method),
              selected: _selectedMethod == method,
              onTap: () {
                setState(() {
                  _selectedMethod = _selectedMethod == method ? null : method;
                });
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 44,
            color: AppColors.textTertiary,
          ),
          const SizedBox(height: 12),
          Text(
            _allPayments.isEmpty
                ? 'No payments recorded yet'
                : 'No matching payments found',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            _allPayments.isEmpty
                ? 'Payments collected via Quick Bill or Record Payment will appear here with trackable Reference IDs.'
                : 'Try clearing filters or entering another Reference ID.',
            textAlign: TextAlign.center,
            style: AppTextStyles.cardSubtitle,
          ),
        ],
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  final String title;
  final String countLabel;
  final String amountLabel;
  final IconData icon;
  final Color accentColor;
  final Color bgColor;
  final bool selected;
  final VoidCallback onTap;

  const _SummaryMiniCard({
    required this.title,
    required this.countLabel,
    required this.amountLabel,
    required this.icon,
    required this.accentColor,
    required this.bgColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: selected ? accentColor : AppColors.cardBorder,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: accentColor),
                ),
                const Spacer(),
                Text(
                  countLabel,
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              amountLabel,
              style: AppTextStyles.cardTitle.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChannelChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.filterChipActiveBg,
      backgroundColor: AppColors.filterChipInactiveBg,
      labelStyle: AppTextStyles.pillBadgeText.copyWith(
        color: selected
            ? AppColors.filterChipActiveText
            : AppColors.filterChipInactiveText,
      ),
      side: BorderSide(
        color: selected ? AppColors.primaryBlueBorder : Colors.transparent,
      ),
    );
  }
}

class _PaymentHistoryCard extends StatelessWidget {
  final PaymentTransactionRecord record;
  final VoidCallback onTap;
  final VoidCallback onCopyRef;

  const _PaymentHistoryCard({
    required this.record,
    required this.onTap,
    required this.onCopyRef,
  });

  @override
  Widget build(BuildContext context) {
    final isOnline = record.channel == PaymentChannel.online;
    final channelColor =
        isOnline ? const Color(0xFF1D4ED8) : const Color(0xFF047857);
    final channelBg =
        isOnline ? const Color(0xFFDBEAFE) : const Color(0xFFD1FAE5);
    final symbol = Money.symbolFor(record.currency);

    return Material(
      color: AppColors.background,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppDimensions.borderRadiusLarge,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: channelBg,
                      borderRadius: AppDimensions.borderRadiusPill,
                    ),
                    child: Text(
                      '${record.channel.label} · ${record.methodLabel}',
                      style: AppTextStyles.pillBadgeText.copyWith(
                        fontSize: 11,
                        color: channelColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      record.referenceId,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 12,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: onCopyRef,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.clientName,
                          style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${record.invoiceNumber} · ${DateFormat('dd MMM yyyy, hh:mm a').format(record.paidAt)}',
                          style: AppTextStyles.cardSubtitle.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$symbol${record.amount.toStringAsFixed(2)}',
                        style: AppTextStyles.billAmount.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        record.invoiceStatus,
                        style: AppTextStyles.pillBadgeText.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        record.itemsSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardSubtitle.copyWith(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (record.items.isNotEmpty)
                      Text(
                        '${record.items.length} item${record.items.length == 1 ? '' : 's'}',
                        style: AppTextStyles.cardSubtitle.copyWith(
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
