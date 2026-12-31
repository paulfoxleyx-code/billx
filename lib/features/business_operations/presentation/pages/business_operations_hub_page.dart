import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../products/domain/entities/product_batch_item.dart';
import '../../../products/domain/entities/product_item.dart';
import '../../../products/domain/entities/shrinkage_reason.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../../products/presentation/pages/edit_product_page.dart';
import '../../../products/presentation/pages/product_details_page.dart';
import '../../domain/entities/business_domain_models.dart';
import '../../domain/entities/business_vertical_catalog.dart';
import '../../domain/entities/business_vertical_spec.dart';
import 'business_operations_settings_page.dart';

/// Executive Senior Manager Operations Hub adapted dynamically to the merchant's
/// selected business vertical. Zero dummy data: all KPIs, stock alerts,
/// registers, and team ledgers derive strictly from real local SQLite records.
class BusinessOperationsHubPage extends StatefulWidget {
  final BusinessVerticalSpec? specOverride;

  const BusinessOperationsHubPage({
    super.key,
    this.specOverride,
  });

  @override
  State<BusinessOperationsHubPage> createState() =>
      _BusinessOperationsHubPageState();
}

class _BusinessOperationsHubPageState extends State<BusinessOperationsHubPage> {
  int _activeTab = 0;
  bool _loading = true;
  bool _busy = false;
  String _registerSearch = '';

  late BusinessVerticalSpec _spec;
  BusinessOperationsSettings _settings = const BusinessOperationsSettings();
  InventoryCapabilities _caps = const InventoryCapabilities();
  List<ProductItem> _products = const [];
  Map<String, VerticalProductSpecs> _productSpecs = const {};
  Map<String, List<ProductBatchItem>> _batchesByProduct = const {};
  List<VerticalTeamMember> _teamMembers = const [];
  List<VerticalBillTag> _billTags = const [];

  @override
  void initState() {
    super.initState();
    _spec = _resolveSpec();
    _loadData();
  }

  BusinessVerticalSpec _resolveSpec() {
    if (widget.specOverride != null) return widget.specOverride!;
    final prefs = _readPrefs();
    return BusinessVerticalCatalog.resolve(
      businessType: prefs.businessType,
      category: prefs.businessCategory,
      isCustomCategory: prefs.isCustomCategory,
    );
  }

  OnboardingPreferences _readPrefs() {
    try {
      final s = context.read<AccountBloc>().state;
      if (s is AccountLoadedState) return s.preferences;
    } catch (_) {}
    return const OnboardingPreferences();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final prefs = _readPrefs();
      final spec = widget.specOverride ??
          BusinessVerticalCatalog.resolve(
            businessType: prefs.businessType,
            category: prefs.businessCategory,
            isCustomCategory: prefs.isCustomCategory,
          );
      final caps = prefs.effectiveInventoryCapabilities;
      final store = InjectionContainer.businessOperationsStore;

      final settings = await store.getSettings(spec);
      final products = await InjectionContainer.getProductsUseCase();
      final specs = await store.getAllProductSpecs(verticalKey: spec.key);
      final team = await store.getTeamMembers(verticalKey: spec.key);
      final tags = await store.getBillTags(verticalKey: spec.key);

      final batchesMap = <String, List<ProductBatchItem>>{};
      if (caps.trackInventory &&
          (caps.trackExpiryAndBatches || settings.blockExpiredBatchSales)) {
        for (final p in products.where((p) => !p.isService)) {
          try {
            final list = await InjectionContainer.getProductBatchesUseCase(p.id);
            if (list.isNotEmpty) {
              batchesMap[p.id] = list;
            }
          } catch (_) {}
        }
      }

      if (!mounted) return;
      setState(() {
        _spec = spec;
        _settings = settings;
        _caps = caps;
        _products = products;
        _productSpecs = specs;
        _batchesByProduct = batchesMap;
        _teamMembers = team;
        _billTags = tags;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _syncBlocsAfterChange() {
    try {
      context.read<ProductsBloc>().add(const LoadProductsEvent());
    } catch (_) {}
  }

  Future<void> _applyNearExpiryMarkdown(
    ProductItem product,
    double discountPercent,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final factor = (100 - discountPercent) / 100.0;
      final nextPrice = double.parse((product.price * factor).toStringAsFixed(2));
      await InjectionContainer.updateProductUseCase(
        product.copyWith(price: nextPrice),
      );
      _syncBlocsAfterChange();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Updated ${product.name} clearance price to ₹${nextPrice.toStringAsFixed(0)} (-${discountPercent.toInt()}%)',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _writeOffExpiredBatch(
    ProductItem product,
    ProductBatchItem batch,
  ) async {
    if (_busy || batch.quantityMilli <= 0) return;
    setState(() => _busy = true);
    try {
      await InjectionContainer.adjustStockUseCase(
        productId: product.id,
        delta: -QuantityFormatter.toLegacyInt(
          batch.quantityMilli,
          minimumOneIfPositive: true,
        ),
        deltaMilli: -batch.quantityMilli,
        reason: 'Expired batch write-off (${batch.batchNumber})',
        reasonCode: StockAdjustmentReasonCode.expired.code,
        batchId: batch.id,
      );
      _syncBlocsAfterChange();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Wrote off expired batch ${batch.batchNumber} for ${product.name}',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAddTeamMemberDialog() async {
    final created = await showDialog<VerticalTeamMember>(
      context: context,
      builder: (_) => _HubAddTeamDialog(spec: _spec),
    );
    if (created == null) return;
    await InjectionContainer.businessOperationsStore.saveTeamMember(created);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: CommonAppBar(
        title: _spec.hubTitle,
        subtitle: _spec.hubSubtitle,
        showBackButton: true,
        backgroundColor: AppColors.scaffoldBackground,
        actions: [
          IconButton(
            key: const ValueKey('hub_open_settings_btn'),
            tooltip: 'Operations Settings',
            icon: const Icon(Icons.tune_outlined),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const BusinessOperationsSettingsPage(),
                ),
              );
              await _loadData();
            },
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: _spec.accentColor),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: Column(
                children: [
                  _buildKpiStrip(),
                  _buildTabBar(),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: _buildActiveTabBody(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildKpiStrip() {
    final physicalCount = _products.where((p) => !p.isService).length;
    final serviceCount = _products.where((p) => p.isService).length;
    final lowStockCount = _products
        .where((p) => !p.isService && (p.isOutOfStock || p.isLowStockWarning))
        .length;
    final totalTaggedRevenue =
        _billTags.fold<double>(0.0, (s, t) => s + t.totalAmount);
    final totalComm =
        _billTags.fold<double>(0.0, (s, t) => s + t.commissionEarned);
    final itemsWithSpecs =
        _products.where((p) => _productSpecs[p.id]?.hasAnyAttribute == true).length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      color: _spec.accentSoftBg,
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _kpiChip(
            _spec.isServiceVertical ? 'Services Listed' : 'Active SKUs',
            '${_spec.isServiceVertical ? serviceCount : physicalCount}',
            _spec.accentColor,
          ),
          _kpiChip(
            _spec.isServiceVertical ? 'Logged Jobs' : 'Low / Out Stock',
            '${_spec.isServiceVertical ? _billTags.length : lowStockCount}',
            _spec.isServiceVertical
                ? const Color(0xFF1D4ED8)
                : (lowStockCount > 0
                    ? AppColors.statusOverdueText
                    : const Color(0xFF047857)),
          ),
          _kpiChip(
            'Specs Complete',
            '$itemsWithSpecs / ${_products.length}',
            const Color(0xFF6D28D9),
          ),
          _kpiChip(
            'Tagged Sales',
            '₹${totalTaggedRevenue.toStringAsFixed(0)}',
            const Color(0xFF047857),
          ),
          if (_settings.enableTeamAttribution)
            _kpiChip(
              'Team Commission',
              '₹${totalComm.toStringAsFixed(0)}',
              const Color(0xFFB45309),
            ),
        ],
      ),
    );
  }

  Widget _kpiChip(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _spec.accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = [
      (Icons.analytics_outlined, 'Overview'),
      (Icons.receipt_long_outlined, 'Register (${_billTags.length})'),
      (Icons.groups_outlined, 'Team (${_teamMembers.length})'),
      (Icons.rule_outlined, 'Rules'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: List.generate(tabs.length, (idx) {
          final selected = _activeTab == idx;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              key: ValueKey('hub_tab_$idx'),
              avatar: Icon(
                tabs[idx].$1,
                size: 16,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
              label: Text(tabs[idx].$2),
              selected: selected,
              selectedColor: _spec.accentColor,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
              onSelected: (_) => setState(() => _activeTab = idx),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildActiveTabBody() {
    switch (_activeTab) {
      case 0:
        return _buildOverviewTab();
      case 1:
        return _buildRegisterTab();
      case 2:
        return _buildTeamTab();
      default:
        return _buildRulesTab();
    }
  }

  Widget _buildOverviewTab() {
    final physicalItems = _products.where((p) => !p.isService).toList();
    final lowStockItems = physicalItems
        .where((p) => p.isOutOfStock || p.isLowStockWarning)
        .toList();
    final missingSpecItems = _products
        .where((p) => !(_productSpecs[p.id]?.hasAnyAttribute ?? false))
        .toList();

    final expiryAlertDays = _caps.expiryAlertDays;
    final expiredBatches = <(ProductItem, ProductBatchItem)>[];
    final nearExpiryProducts = <ProductItem>[];

    for (final p in physicalItems) {
      final batches = _batchesByProduct[p.id] ?? const [];
      for (final b in batches) {
        if (b.quantityMilli <= 0) continue;
        if (b.isExpiredAt()) {
          expiredBatches.add((p, b));
        }
      }
      if (p.isExpiringWithinDays(expiryAlertDays) && !p.isExpiredNearestAt()) {
        nearExpiryProducts.add(p);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          title: '${_spec.displayName} Manager Capabilities',
          child: Column(
            children: _spec.managerHighlights
                .map(
                  (h) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 16,
                          color: _spec.accentColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            h,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (expiredBatches.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionCard(
            title: 'Expired Batch Write-Off Queue (${expiredBatches.length})',
            child: Column(
              children: expiredBatches.map((entry) {
                final product = entry.$1;
                final batch = entry.$2;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${product.name} · Batch ${batch.batchNumber}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Qty: ${batch.formattedQuantity} ${product.unit}',
                  ),
                  trailing: TextButton(
                    onPressed: _busy
                        ? null
                        : () => _writeOffExpiredBatch(product, batch),
                    child: const Text(
                      'Write Off',
                      style: TextStyle(color: AppColors.statusOverdueText),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        if (nearExpiryProducts.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionCard(
            title:
                'Near-Expiry Clearance Queue (${nearExpiryProducts.length})',
            child: Column(
              children: nearExpiryProducts.map((p) {
                final exp = p.nearestExpiryDate;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    p.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    exp != null
                        ? '₹${p.price.toStringAsFixed(0)} · Exp ${DateFormat('d MMM yyyy').format(exp)}'
                        : '₹${p.price.toStringAsFixed(0)} · Expiring soon',
                  ),
                  trailing: OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _applyNearExpiryMarkdown(p, 15),
                    child: const Text('-15% Clear'),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        if (!_spec.isServiceVertical && lowStockItems.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionCard(
            title: 'Low / Out-of-Stock Reorder Watch (${lowStockItems.length})',
            child: Column(
              children: lowStockItems.take(8).map((p) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    p.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Remaining: ${p.formattedStockQuantity} ${p.unit}'
                    '${p.suggestedReorderQuantity > 0 ? ' · Suggest +${QuantityFormatter.formatDouble(p.suggestedReorderQuantity)}' : ''}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProductDetailsPage(product: p),
                      ),
                    );
                    await _loadData();
                  },
                );
              }).toList(),
            ),
          ),
        ],
        if (_spec.itemFields.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionCard(
            title: missingSpecItems.isEmpty
                ? 'All Items Have Vertical Specs Filled'
                : 'Items Missing ${_spec.displayName} Details (${missingSpecItems.length})',
            child: missingSpecItems.isEmpty
                ? Text(
                    _products.isEmpty
                        ? 'No items added yet. Items you add will appear here for auditing.'
                        : '100% of your catalogue has structured ${_spec.displayName} specs.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  )
                : Column(
                    children: missingSpecItems.take(8).map((p) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.name),
                        subtitle: Text(
                          'Tap to add ${_spec.itemFields.map((f) => f.label).take(2).join(' & ')}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.edit_outlined, size: 18),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EditProductPage(product: p),
                            ),
                          );
                          await _loadData();
                        },
                      );
                    }).toList(),
                  ),
          ),
        ],
      ],
    );
  }

  Widget _buildRegisterTab() {
    final q = _registerSearch.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _billTags
        : _billTags.where((t) {
            if (t.invoiceNumber.toLowerCase().contains(q)) return true;
            if ((t.customerName ?? '').toLowerCase().contains(q)) return true;
            if (t.teamMemberName.toLowerCase().contains(q)) return true;
            for (final v in t.contextFields.values) {
              if (v.toLowerCase().contains(q)) return true;
            }
            for (final item in t.itemNames) {
              if (item.toLowerCase().contains(q)) return true;
            }
            return false;
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const ValueKey('hub_register_search_input'),
          decoration: InputDecoration(
            hintText:
                'Search ${_spec.registerTitle} (invoice, serial, customer, ${_spec.teamRoleTitle})...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
          ),
          onChanged: (v) => setState(() => _registerSearch = v),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          _sectionCard(
            title: _spec.registerTitle,
            child: const Text(
              'No register entries recorded yet. Complete a Quick Counter Bill to log entries automatically.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          )
        else
          for (final tag in filtered)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tag.invoiceNumber,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '₹${tag.totalAmount.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: _spec.accentColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${tag.customerName ?? 'Walk-in'} · ${DateFormat('d MMM yyyy, h:mm a').format(tag.createdAt.toLocal())}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (tag.teamMemberName.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${_spec.teamRoleTitle}: ${tag.teamMemberName}'
                      '${tag.commissionEarned > 0 ? ' (Comm: ₹${tag.commissionEarned.toStringAsFixed(0)})' : ''}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (tag.contextFields.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: tag.contextFields.entries
                          .where((e) => e.value.trim().isNotEmpty)
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _spec.accentSoftBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: _spec.accentBorder),
                              ),
                              child: Text(
                                '${_billFieldLabel(e.key)}: ${e.value}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
      ],
    );
  }

  Widget _buildTeamTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const ValueKey('hub_add_team_btn'),
            onPressed: _openAddTeamMemberDialog,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text('Add ${_spec.teamRoleTitle}'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _spec.accentColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_teamMembers.isEmpty)
          _sectionCard(
            title: '${_spec.teamRoleTitle}s & Payouts',
            child: Text(
              'No ${_spec.teamRoleTitle.toLowerCase()}s added yet. Tap "Add ${_spec.teamRoleTitle}" above to start tracking real sales attribution & commissions.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          for (final member in _teamMembers)
            Builder(
              builder: (_) {
                final memberBills = _billTags
                    .where(
                      (t) =>
                          t.teamMemberName.trim().toLowerCase() ==
                          member.name.trim().toLowerCase(),
                    )
                    .toList();
                final billedTotal = memberBills.fold<double>(
                  0.0,
                  (s, t) => s + t.totalAmount,
                );
                final commTotal = memberBills.fold<double>(
                  0.0,
                  (s, t) => s + t.commissionEarned,
                );
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppDimensions.borderRadiusLarge,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${member.roleLabel} · ${member.commissionPercent.toStringAsFixed(1)}% comm',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${memberBills.length} bills · ₹${billedTotal.toStringAsFixed(0)} sales · ₹${commTotal.toStringAsFixed(0)} comm',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _spec.accentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.statusOverdueText,
                        ),
                        onPressed: () async {
                          await InjectionContainer.businessOperationsStore
                              .deleteTeamMember(member.id);
                          await _loadData();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
      ],
    );
  }

  Widget _buildRulesTab() {
    return _sectionCard(
      title: 'Active ${_spec.displayName} Rules (SQLite)',
      child: Column(
        children: [
          _ruleRow(
            'Item / Service Vertical Fields',
            _settings.enableItemVerticalSpecs ? 'Enabled' : 'Disabled',
          ),
          _ruleRow(
            '${_spec.teamRoleTitle} Sales Attribution',
            _settings.enableTeamAttribution ? 'Enabled' : 'Disabled',
          ),
          _ruleRow(
            'Counter ${_spec.billContextTitle}',
            _settings.enableBillJobContext ? 'Expanded' : 'Collapsed',
          ),
          if (!_spec.isServiceVertical)
            _ruleRow(
              'Strict Expired Batch Block',
              _settings.blockExpiredBatchSales ? 'Blocking' : 'Off',
            ),
          if (_spec.key == 'pharmacy')
            _ruleRow(
              'Schedule H / X Rx Enforcement',
              _settings.requireRxForControlledItems ? 'Mandatory' : 'Optional',
            ),
          _ruleRow(
            'Default Warranty',
            '${_settings.defaultWarrantyDays} days',
          ),
          _ruleRow(
            'Return / Exchange Window',
            '${_settings.defaultReturnWindowDays} days',
          ),
          if (_spec.supportsOrderTokenCounter)
            _ruleRow(
              'Next Sequential Token / Job No.',
              '#${_settings.nextTokenNumber}',
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const BusinessOperationsSettingsPage(),
                  ),
                );
                await _loadData();
              },
              icon: const Icon(Icons.tune_outlined),
              label: const Text('Edit Operations Settings'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ruleRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppDimensions.borderRadiusLarge,
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      ),
    );
  }

  String _billFieldLabel(String key) {
    for (final f in _spec.billFields) {
      if (f.key == key) return f.label;
    }
    return key;
  }
}

class _HubAddTeamDialog extends StatefulWidget {
  final BusinessVerticalSpec spec;

  const _HubAddTeamDialog({required this.spec});

  @override
  State<_HubAddTeamDialog> createState() => _HubAddTeamDialogState();
}

class _HubAddTeamDialogState extends State<_HubAddTeamDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _commissionCtrl;
  late final TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _roleCtrl = TextEditingController(text: widget.spec.teamRoleTitle);
    _commissionCtrl = TextEditingController(text: '0');
    _phoneCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _commissionCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        'Add ${widget.spec.teamRoleTitle}',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('hub_team_name_input'),
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: '${widget.spec.teamRoleTitle} Name',
                hintText: 'Enter full name',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _roleCtrl,
              decoration: const InputDecoration(
                labelText: 'Role / Specialty',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('hub_team_commission_input'),
              controller: _commissionCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Commission Rate (%)',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (Optional)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const ValueKey('hub_save_team_btn'),
          onPressed: () {
            final cleanName = _nameCtrl.text.trim();
            if (cleanName.isEmpty) return;
            final comm = (double.tryParse(_commissionCtrl.text.trim()) ?? 0.0)
                .clamp(0.0, 50.0);
            Navigator.of(context).pop(
              VerticalTeamMember(
                id: 'tm_${DateTime.now().microsecondsSinceEpoch}',
                verticalKey: widget.spec.key,
                name: cleanName,
                roleLabel: _roleCtrl.text.trim().isEmpty
                    ? widget.spec.teamRoleTitle
                    : _roleCtrl.text.trim(),
                commissionPercent: comm,
                phone: _phoneCtrl.text.trim(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
