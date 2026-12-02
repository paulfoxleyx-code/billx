import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/thermal_printer_service.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/domain/usecases/get_onboarding_preferences_usecase.dart';
import '../../../account/domain/usecases/get_user_profile_usecase.dart';
import '../../data/datasources/catalog_json_loader.dart';
import '../../data/services/barcode_label_pdf_service.dart';
import '../../domain/entities/barcode_label_item.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/usecases/generate_missing_barcodes_usecase.dart';
import '../../domain/usecases/get_products_usecase.dart';
import 'barcode_labels_event.dart';
import 'barcode_labels_state.dart';

typedef PrintBarcodeLabelsCallback = Future<bool> Function({
  required List<BarcodeLabelItem> items,
  required BarcodeSettings settings,
  PaperSize paperSize,
  String businessName,
});

typedef ShareBarcodeLabelsPdfCallback = Future<void> Function({
  required List<BarcodeLabelItem> items,
  required BarcodeSettings settings,
  String businessName,
});

/// Route-scoped BLoC driving [BarcodeLabelsPage] selection, copies, search,
/// missing-barcode generation, thermal printing, and PDF label sharing.
class BarcodeLabelsBloc extends Bloc<BarcodeLabelsEvent, BarcodeLabelsState> {
  final GetProductsUseCase getProductsUseCase;
  final GenerateMissingBarcodesUseCase generateMissingBarcodesUseCase;
  final GetOnboardingPreferencesUseCase getOnboardingPreferencesUseCase;
  final GetUserProfileUseCase getUserProfileUseCase;
  final PrintBarcodeLabelsCallback _printLabels;
  final ShareBarcodeLabelsPdfCallback _sharePdf;

  BarcodeLabelsBloc({
    required this.getProductsUseCase,
    required this.generateMissingBarcodesUseCase,
    required this.getOnboardingPreferencesUseCase,
    required this.getUserProfileUseCase,
    PrintBarcodeLabelsCallback? printLabelsCallback,
    ShareBarcodeLabelsPdfCallback? sharePdfCallback,
  })  : _printLabels = printLabelsCallback ?? _defaultPrintLabels,
        _sharePdf = sharePdfCallback ?? _defaultSharePdf,
        super(const BarcodeLabelsInitialState()) {
    on<LoadBarcodeLabelsEvent>(_onLoad);
    on<SearchBarcodeLabelsEvent>(_onSearch);
    on<FilterBarcodeLabelsCategoryEvent>(_onFilterCategory);
    on<ToggleBarcodeLabelSelectionEvent>(_onToggleSelection);
    on<SelectAllBarcodeLabelsEvent>(_onSelectAll);
    on<UpdateBarcodeLabelCopiesEvent>(_onUpdateCopies);
    on<GenerateMissingBarcodesEvent>(_onGenerateMissing);
    on<PrintBarcodeLabelsEvent>(_onPrintThermal);
    on<ShareBarcodeLabelsPdfEvent>(_onSharePdf);
  }

  static Future<bool> _defaultPrintLabels({
    required List<BarcodeLabelItem> items,
    required BarcodeSettings settings,
    PaperSize paperSize = PaperSize.mm58,
    String businessName = '',
  }) {
    return ThermalPrinterService.instance.printBarcodeLabels(
      items: items,
      settings: settings,
      paperSize: paperSize,
      businessName: businessName,
    );
  }

  static Future<void> _defaultSharePdf({
    required List<BarcodeLabelItem> items,
    required BarcodeSettings settings,
    String businessName = '',
  }) async {
    await BarcodeLabelPdfService.sharePdf(
      items: items,
      settings: settings,
      businessName: businessName,
    );
  }

  Future<void> _onLoad(
    LoadBarcodeLabelsEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) async {
    emit(const BarcodeLabelsLoadingState());
    try {
      final prefs = await getOnboardingPreferencesUseCase();
      final profile = await getUserProfileUseCase();
      final rawProducts = await getProductsUseCase(
        businessType: prefs.businessType,
      );

      final eligible = <ProductItem>[];
      for (final p in rawProducts) {
        if (p.isService || p.archivedAt != null) continue;
        final pattern = await CatalogJsonLoader.getPatternFor(
          businessType: prefs.businessType,
          category: p.category,
        );
        if (pattern.hasItemCode) {
          eligible.add(p);
        }
      }

      final defaultCopies = prefs.barcodeSettings.defaultCopies.clamp(1, 99);
      final copiesById = <String, int>{
        for (final p in eligible) p.id: defaultCopies,
      };

      final selected = <String>{};
      if (event.preselectedProductId != null) {
        final match = eligible.where(
          (p) =>
              p.id == event.preselectedProductId &&
              p.barcode != null &&
              p.barcode!.trim().isNotEmpty,
        );
        if (match.isNotEmpty) {
          selected.add(match.first.id);
        }
      }

      final categories = _extractCategories(eligible);
      emit(
        BarcodeLabelsLoadedState(
          allProducts: eligible,
          filteredProducts: eligible,
          categories: categories,
          selectedCategory: 'All',
          searchQuery: '',
          selectedIds: selected,
          copiesById: copiesById,
          settings: prefs.barcodeSettings,
          businessName: profile.storeName,
          thermalPaperSize: prefs.paperSize,
        ),
      );
    } catch (e) {
      emit(BarcodeLabelsErrorState(e.toString()));
    }
  }

  void _onSearch(
    SearchBarcodeLabelsEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    emit(
      current.copyWith(
        searchQuery: event.query,
        filteredProducts: _applyFilter(
          allProducts: current.allProducts,
          category: current.selectedCategory,
          query: event.query,
        ),
      ),
    );
  }

  void _onFilterCategory(
    FilterBarcodeLabelsCategoryEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    emit(
      current.copyWith(
        selectedCategory: event.category,
        filteredProducts: _applyFilter(
          allProducts: current.allProducts,
          category: event.category,
          query: current.searchQuery,
        ),
      ),
    );
  }

  void _onToggleSelection(
    ToggleBarcodeLabelSelectionEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    final nextSelected = Set<String>.from(current.selectedIds);
    if (nextSelected.contains(event.productId)) {
      nextSelected.remove(event.productId);
    } else {
      final hasBarcode = current.allProducts.any(
        (p) =>
            p.id == event.productId &&
            p.barcode != null &&
            p.barcode!.trim().isNotEmpty,
      );
      if (hasBarcode) {
        nextSelected.add(event.productId);
      }
    }
    emit(current.copyWith(selectedIds: nextSelected));
  }

  void _onSelectAll(
    SelectAllBarcodeLabelsEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    final printableIds = current.filteredProducts
        .where((p) => p.barcode != null && p.barcode!.trim().isNotEmpty)
        .map((p) => p.id)
        .toSet();
    final shouldSelect = event.selectAll ?? !current.areAllFilteredSelected;
    final nextSelected = Set<String>.from(current.selectedIds);
    if (shouldSelect) {
      nextSelected.addAll(printableIds);
    } else {
      nextSelected.removeAll(printableIds);
    }
    emit(current.copyWith(selectedIds: nextSelected));
  }

  void _onUpdateCopies(
    UpdateBarcodeLabelCopiesEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    final nextCopies = Map<String, int>.from(current.copiesById);
    nextCopies[event.productId] = event.copies.clamp(1, 99);
    emit(current.copyWith(copiesById: nextCopies));
  }

  Future<void> _onGenerateMissing(
    GenerateMissingBarcodesEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) async {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    emit(current.copyWith(isProcessing: true));
    try {
      final targetIds = current.allProducts.map((p) => p.id).toSet();
      final result = await generateMissingBarcodesUseCase(
        settings: current.settings,
        targetProductIds: targetIds,
      );
      final updatedById = {
        for (final p in result.updatedProducts) p.id: p,
      };
      final nextAll = current.allProducts
          .map((p) => updatedById[p.id] ?? p)
          .toList();
      final nextFiltered = _applyFilter(
        allProducts: nextAll,
        category: current.selectedCategory,
        query: current.searchQuery,
      );
      emit(
        current.copyWith(
          allProducts: nextAll,
          filteredProducts: nextFiltered,
          isProcessing: false,
          userMessage: result.updatedCount == 0
              ? 'All products already have barcodes'
              : 'Generated barcodes for ${result.updatedCount} product(s)',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isProcessing: false,
          userMessage: 'Failed to generate barcodes: $e',
        ),
      );
    }
  }

  Future<void> _onPrintThermal(
    PrintBarcodeLabelsEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) async {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    final items = current.selectedItems;
    if (items.isEmpty) {
      emit(current.copyWith(userMessage: 'Select at least one product to print'));
      return;
    }
    emit(current.copyWith(isProcessing: true));
    try {
      final paper = current.thermalPaperSize.contains('80')
          ? PaperSize.mm80
          : PaperSize.mm58;
      final ok = await _printLabels(
        items: items,
        settings: current.settings,
        paperSize: paper,
        businessName: current.businessName,
      );
      emit(
        current.copyWith(
          isProcessing: false,
          userMessage: ok
              ? 'Barcode labels sent to thermal printer'
              : 'No thermal printer connected. Check Bluetooth Printer Settings.',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isProcessing: false,
          userMessage: 'Thermal print failed: $e',
        ),
      );
    }
  }

  Future<void> _onSharePdf(
    ShareBarcodeLabelsPdfEvent event,
    Emitter<BarcodeLabelsState> emit,
  ) async {
    if (state is! BarcodeLabelsLoadedState) return;
    final current = state as BarcodeLabelsLoadedState;
    final items = current.selectedItems;
    if (items.isEmpty) {
      emit(current.copyWith(userMessage: 'Select at least one product to export'));
      return;
    }
    emit(current.copyWith(isProcessing: true));
    try {
      await _sharePdf(
        items: items,
        settings: current.settings,
        businessName: current.businessName,
      );
      emit(
        current.copyWith(
          isProcessing: false,
          userMessage: 'Barcode label PDF ready',
        ),
      );
    } catch (e) {
      emit(
        current.copyWith(
          isProcessing: false,
          userMessage: 'Failed to share PDF: $e',
        ),
      );
    }
  }

  List<String> _extractCategories(List<ProductItem> products) {
    final seen = <String>{};
    for (final p in products) {
      final cat = p.category.trim();
      if (cat.isNotEmpty) seen.add(cat);
    }
    return ['All', ...seen];
  }

  List<ProductItem> _applyFilter({
    required List<ProductItem> allProducts,
    required String category,
    required String query,
  }) {
    final q = query.trim().toLowerCase();
    return allProducts.where((p) {
      final matchesCat =
          category == 'All' || p.category.toLowerCase() == category.toLowerCase();
      final matchesQuery = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          (p.barcode?.toLowerCase().contains(q) ?? false);
      return matchesCat && matchesQuery;
    }).toList();
  }
}
