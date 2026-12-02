import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../domain/entities/product_item.dart';
import '../bloc/barcode_labels_bloc.dart';
import '../bloc/barcode_labels_event.dart';
import '../bloc/barcode_labels_state.dart';

/// Page for selecting products, setting copy counts, generating missing
/// barcodes, and printing or exporting barcode labels (PDF / Thermal).
class BarcodeLabelsPage extends StatefulWidget {
  const BarcodeLabelsPage({super.key});

  @override
  State<BarcodeLabelsPage> createState() => _BarcodeLabelsPageState();
}

class _BarcodeLabelsPageState extends State<BarcodeLabelsPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmGenerateMissing(
    BuildContext context,
    BarcodeLabelsLoadedState state,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Generate missing barcodes?'),
        content: Text(
          'Assign unique ${state.settings.defaultType.displayName} barcodes to '
          '${state.missingBarcodeCount} product(s) that currently do not have one.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('confirm_generate_missing_btn'),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Generate'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context
          .read<BarcodeLabelsBloc>()
          .add(const GenerateMissingBarcodesEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          'Barcode Labels',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: BlocConsumer<BarcodeLabelsBloc, BarcodeLabelsState>(
        listener: (context, state) {
          if (state is BarcodeLabelsLoadedState && state.userMessage != null) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.userMessage!),
                backgroundColor: AppColors.primaryBlue,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is BarcodeLabelsInitialState ||
              state is BarcodeLabelsLoadingState) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            );
          }

          if (state is BarcodeLabelsErrorState) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 44,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context
                          .read<BarcodeLabelsBloc>()
                          .add(const LoadBarcodeLabelsEvent()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final loaded = state as BarcodeLabelsLoadedState;
          return Column(
            children: [
              _buildFilterHeader(context, loaded),
              Expanded(
                child: loaded.filteredProducts.isEmpty
                    ? Center(
                        child: Text(
                          loaded.allProducts.isEmpty
                              ? 'No eligible products found'
                              : 'No products match this filter',
                          style: AppTextStyles.cardSubtitle,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: loaded.filteredProducts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) => _buildProductRow(
                          context,
                          loaded,
                          loaded.filteredProducts[index],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: BlocBuilder<BarcodeLabelsBloc, BarcodeLabelsState>(
        builder: (context, state) {
          if (state is! BarcodeLabelsLoadedState) {
            return const SizedBox.shrink();
          }
          final hasSelected = state.selectedCount > 0 && !state.isProcessing;
          return ResponsiveBottomBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${state.selectedCount} product(s) · '
                  '${state.totalCopiesSelected} label(s) · '
                  '${state.settings.labelSize.displayName}',
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('labels_print_thermal_btn'),
                        onPressed: hasSelected
                            ? () => context
                                .read<BarcodeLabelsBloc>()
                                .add(const PrintBarcodeLabelsEvent())
                            : null,
                        icon: const Icon(Icons.print_outlined, size: 18),
                        label: const Text('Print'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryBlue,
                          side: const BorderSide(color: AppColors.primaryBlue),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusLarge,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        key: const ValueKey('labels_share_pdf_btn'),
                        onPressed: hasSelected
                            ? () => context
                                .read<BarcodeLabelsBloc>()
                                .add(const ShareBarcodeLabelsPdfEvent())
                            : null,
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                        label: const Text('Save / share PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusLarge,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterHeader(
    BuildContext context,
    BarcodeLabelsLoadedState state,
  ) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('barcode_labels_search_input'),
            controller: _searchController,
            onChanged: (value) => context
                .read<BarcodeLabelsBloc>()
                .add(SearchBarcodeLabelsEvent(value)),
            decoration: InputDecoration(
              hintText: 'Search products or barcodes',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: AppColors.searchBarBg,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: state.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = state.categories[index];
                final isActive = cat == state.selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: isActive,
                  onSelected: (_) => context
                      .read<BarcodeLabelsBloc>()
                      .add(FilterBarcodeLabelsCategoryEvent(cat)),
                  selectedColor: AppColors.primaryBlueLight,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive
                        ? AppColors.primaryBlue
                        : AppColors.textPrimary,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                key: const ValueKey('labels_select_all_btn'),
                onPressed: state.printableFilteredCount == 0
                    ? null
                    : () => context
                        .read<BarcodeLabelsBloc>()
                        .add(const SelectAllBarcodeLabelsEvent()),
                icon: Icon(
                  state.areAllFilteredSelected
                      ? Icons.check_box
                      : Icons.check_box_outline_blank,
                  size: 18,
                ),
                label: Text(
                  state.areAllFilteredSelected ? 'Deselect all' : 'Select all',
                ),
              ),
              OutlinedButton.icon(
                key: const ValueKey('generate_missing_barcodes_btn'),
                onPressed: state.isProcessing || state.missingBarcodeCount == 0
                    ? null
                    : () => _confirmGenerateMissing(context, state),
                icon: const Icon(Icons.auto_awesome, size: 16),
                label: const Text('Generate missing barcodes'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductRow(
    BuildContext context,
    BarcodeLabelsLoadedState state,
    ProductItem product,
  ) {
    final code = (product.barcode ?? '').trim();
    final hasBarcode = code.isNotEmpty;
    final isSelected = state.selectedIds.contains(product.id);
    final copies = state.copiesById[product.id] ?? state.settings.defaultCopies;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(
          color: isSelected ? AppColors.primaryBlue : AppColors.cardBorder,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Checkbox(
            key: ValueKey('label_checkbox_${product.id}'),
            value: isSelected,
            activeColor: AppColors.primaryBlue,
            onChanged: hasBarcode
                ? (_) => context
                    .read<BarcodeLabelsBloc>()
                    .add(ToggleBarcodeLabelSelectionEvent(product.id))
                : null,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasBarcode
                      ? '₹${product.price == product.price.roundToDouble() ? product.price.toInt() : product.price.toStringAsFixed(2)} · $code'
                      : 'No barcode assigned',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardSubtitle.copyWith(
                    fontSize: 12.5,
                    color: hasBarcode
                        ? AppColors.textSecondary
                        : Colors.orange.shade700,
                  ),
                ),
              ],
            ),
          ),
          if (hasBarcode)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: ValueKey('copies_dec_${product.id}'),
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  onPressed: copies > 1
                      ? () => context.read<BarcodeLabelsBloc>().add(
                            UpdateBarcodeLabelCopiesEvent(
                              productId: product.id,
                              copies: copies - 1,
                            ),
                          )
                      : null,
                ),
                Text(
                  '$copies',
                  key: ValueKey('copies_val_${product.id}'),
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  key: ValueKey('copies_inc_${product.id}'),
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  onPressed: copies < 99
                      ? () => context.read<BarcodeLabelsBloc>().add(
                            UpdateBarcodeLabelCopiesEvent(
                              productId: product.id,
                              copies: copies + 1,
                            ),
                          )
                      : null,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
