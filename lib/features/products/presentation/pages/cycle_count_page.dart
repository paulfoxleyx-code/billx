import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/database/app_database_models.dart';
import '../../../../core/services/barcode_scanner_service.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/services/barcode_payload_parser.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';

/// Bulk physical stocktake / cycle count screen enabled for retail, warehouse,
/// pharmacy, and supermarket categories.
class CycleCountPage extends StatefulWidget {
  final bool allowFractionalQuantities;

  const CycleCountPage({
    super.key,
    required this.allowFractionalQuantities,
  });

  @override
  State<CycleCountPage> createState() => _CycleCountPageState();
}

class _CycleCountPageState extends State<CycleCountPage> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, TextEditingController> _countControllers = {};
  final Map<String, int> _countedMilliById = {};
  final TextEditingController _notesController = TextEditingController();
  bool _onlyVariances = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _searchController.dispose();
    _notesController.dispose();
    for (final c in _countControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(ProductItem p) {
    return _countControllers.putIfAbsent(p.id, () {
      return TextEditingController(
        text: p.formattedStockQuantity,
      );
    });
  }

  void _updateCount(ProductItem p, int newMilli) {
    final safeMilli = newMilli < 0 ? 0 : newMilli;
    setState(() {
      if (safeMilli == p.effectiveStockMilli) {
        _countedMilliById.remove(p.id);
      } else {
        _countedMilliById[p.id] = safeMilli;
      }
      final ctrl = _controllerFor(p);
      final formatted = QuantityFormatter.formatMilli(safeMilli);
      if (ctrl.text != formatted) {
        ctrl.text = formatted;
      }
    });
  }

  void _commitStocktake(List<ProductItem> trackableProducts) {
    if (_isSubmitting) return;
    final inputs = <CycleCountItemInput>[];
    final note = _notesController.text.trim();
    for (final p in trackableProducts) {
      final countedMilli = _countedMilliById[p.id];
      if (countedMilli == null || countedMilli == p.effectiveStockMilli) {
        continue;
      }
      inputs.add(
        CycleCountItemInput(
          productId: p.id,
          countedMilli: countedMilli,
          note: note.isEmpty ? null : note,
        ),
      );
    }

    if (inputs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No count variances to apply'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    context.read<ProductsBloc>().add(CommitCycleCountEvent(inputs));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductsBloc, ProductsState>(
      listener: (context, state) {
        if (state is ProductsLoadedState && _isSubmitting) {
          setState(() => _isSubmitting = false);
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final trackable = state is ProductsLoadedState
            ? state.allProducts.where((p) => !p.isService).toList()
            : <ProductItem>[];

        final query = _searchController.text.trim().toLowerCase();
        final visible = trackable.where((p) {
          if (_onlyVariances &&
              (!_countedMilliById.containsKey(p.id) ||
                  _countedMilliById[p.id] == p.effectiveStockMilli)) {
            return false;
          }
          if (query.isEmpty) return true;
          return p.name.toLowerCase().contains(query) ||
              (p.itemCode?.toLowerCase().contains(query) ?? false) ||
              (p.barcode?.toLowerCase().contains(query) ?? false) ||
              (p.shelfLocation?.toLowerCase().contains(query) ?? false);
        }).toList();

        final changedCount = _countedMilliById.entries.where((e) {
          final p = trackable.where((x) => x.id == e.key).firstOrNull;
          return p != null && e.value != p.effectiveStockMilli;
        }).length;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Text(
              'Physical Stocktake',
              style: AppTextStyles.storeTitle.copyWith(fontSize: 20),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    setState(() => _onlyVariances = !_onlyVariances),
                child: Text(
                  _onlyVariances ? 'Show all' : 'Variances ($changedCount)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: trackable.isEmpty
              ? Center(
                  child: Text(
                    'No trackable physical products found',
                    style: AppTextStyles.cardSubtitle,
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('cycle_count_search_input'),
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText:
                                    'Search item, SKU, shelf, or barcode...',
                                prefixIcon: const Icon(Icons.search, size: 20),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius:
                                      AppDimensions.borderRadiusMedium,
                                  borderSide: const BorderSide(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius:
                                      AppDimensions.borderRadiusMedium,
                                  borderSide: const BorderSide(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Scan barcode',
                            onPressed: () async {
                              final scanned =
                                  await BarcodeScannerService.scanBarcode(
                                context,
                                title: 'Scan Item for Stocktake',
                                subtitle: 'Filter catalog to scanned barcode',
                              );
                              if (scanned == null || !mounted) return;
                              final parsed = BarcodePayloadParser.parseRaw(
                                scanned.code,
                                hintedType: scanned.type,
                              );
                              final code = parsed.barcode.trim();
                              if (code.isEmpty) return;
                              _searchController.text = code;
                              setState(() {});
                            },
                            icon: const Icon(Icons.qr_code_scanner),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final p = visible[index];
                          final ctrl = _controllerFor(p);
                          final countedMilli =
                              _countedMilliById[p.id] ?? p.effectiveStockMilli;
                          final varianceMilli =
                              countedMilli - p.effectiveStockMilli;
                          final hasVariance = varianceMilli != 0;
                          final stepMilli = widget.allowFractionalQuantities
                              ? 500
                              : QuantityFormatter.scale;

                          return Container(
                            key: ValueKey('cycle_count_row_${p.id}'),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: AppDimensions.borderRadiusLarge,
                              border: Border.all(
                                color: hasVariance
                                    ? AppColors.primaryBlue
                                    : AppColors.cardBorder,
                                width: hasVariance ? 1.4 : 1.0,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        p.name,
                                        style: AppTextStyles.cardTitle.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: !hasVariance
                                            ? const Color(0xFFF1F5F9)
                                            : (varianceMilli > 0
                                                ? const Color(0xFFECFDF5)
                                                : const Color(0xFFFEF2F2)),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        !hasVariance
                                            ? 'Match'
                                            : '${varianceMilli > 0 ? '+' : ''}${QuantityFormatter.formatMilli(varianceMilli)} ${p.unit}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: !hasVariance
                                              ? AppColors.textSecondary
                                              : (varianceMilli > 0
                                                  ? const Color(0xFF047857)
                                                  : const Color(0xFFB91C1C)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    Text(
                                      'System: ${p.formattedStockQuantity} ${p.unit}',
                                      style: AppTextStyles.cardSubtitle,
                                    ),
                                    if (p.shelfLocation != null &&
                                        p.shelfLocation!.trim().isNotEmpty)
                                      Text(
                                        '· ${p.shelfLocation!}',
                                        style: AppTextStyles.cardSubtitle
                                            .copyWith(
                                          color: AppColors.primaryBlue,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: countedMilli <= 0
                                          ? null
                                          : () => _updateCount(
                                                p,
                                                countedMilli - stepMilli,
                                              ),
                                      icon: const Icon(Icons.remove_circle_outline),
                                      color: AppColors.primaryBlue,
                                    ),
                                    Expanded(
                                      child: TextField(
                                        key: ValueKey(
                                          'cycle_count_qty_${p.id}',
                                        ),
                                        controller: ctrl,
                                        textAlign: TextAlign.center,
                                        keyboardType:
                                            TextInputType.numberWithOptions(
                                          decimal:
                                              widget.allowFractionalQuantities,
                                        ),
                                        onChanged: (raw) {
                                          final parsed =
                                              QuantityFormatter.tryParseMilli(
                                            raw,
                                            allowFractional: widget
                                                .allowFractionalQuantities,
                                          );
                                          if (parsed != null) {
                                            setState(() {
                                              if (parsed ==
                                                  p.effectiveStockMilli) {
                                                _countedMilliById.remove(p.id);
                                              } else {
                                                _countedMilliById[p.id] =
                                                    parsed < 0 ? 0 : parsed;
                                              }
                                            });
                                          }
                                        },
                                        decoration: InputDecoration(
                                          suffixText: p.unit,
                                          isDense: true,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: AppDimensions
                                                .borderRadiusMedium,
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _updateCount(
                                        p,
                                        countedMilli + stepMilli,
                                      ),
                                      icon: const Icon(Icons.add_circle_outline),
                                      color: AppColors.primaryBlue,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: ResponsiveBottomBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    hintText: 'Stocktake note (e.g. Monthly aisle audit)',
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    key: const ValueKey('commit_cycle_count_btn'),
                    onPressed: _isSubmitting || changedCount == 0
                        ? null
                        : () => _commitStocktake(trackable),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFCBD5E1),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusLarge,
                      ),
                    ),
                    child: Text(
                      changedCount == 0
                          ? 'Enter physical counts above'
                          : 'Apply $changedCount Variance${changedCount == 1 ? '' : 's'}',
                      style: AppTextStyles.actionButtonText.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
