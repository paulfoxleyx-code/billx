import 'package:equatable/equatable.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/barcode_label_item.dart';
import '../../domain/entities/product_item.dart';

abstract class BarcodeLabelsState extends Equatable {
  const BarcodeLabelsState();

  @override
  List<Object?> get props => [];
}

class BarcodeLabelsInitialState extends BarcodeLabelsState {
  const BarcodeLabelsInitialState();
}

class BarcodeLabelsLoadingState extends BarcodeLabelsState {
  const BarcodeLabelsLoadingState();
}

class BarcodeLabelsLoadedState extends BarcodeLabelsState {
  final List<ProductItem> allProducts;
  final List<ProductItem> filteredProducts;
  final List<String> categories;
  final String selectedCategory;
  final String searchQuery;
  final Set<String> selectedIds;
  final Map<String, int> copiesById;
  final BarcodeSettings settings;
  final String businessName;
  final String thermalPaperSize;
  final bool isProcessing;
  final String? userMessage;

  const BarcodeLabelsLoadedState({
    required this.allProducts,
    required this.filteredProducts,
    required this.categories,
    required this.selectedCategory,
    required this.searchQuery,
    required this.selectedIds,
    required this.copiesById,
    required this.settings,
    required this.businessName,
    this.thermalPaperSize = '58mm',
    this.isProcessing = false,
    this.userMessage,
  });

  int get missingBarcodeCount => allProducts
      .where((p) => p.barcode == null || p.barcode!.trim().isEmpty)
      .length;

  int get printableFilteredCount => filteredProducts
      .where((p) => p.barcode != null && p.barcode!.trim().isNotEmpty)
      .length;

  bool get areAllFilteredSelected {
    final printable = filteredProducts
        .where((p) => p.barcode != null && p.barcode!.trim().isNotEmpty)
        .toList();
    if (printable.isEmpty) return false;
    return printable.every((p) => selectedIds.contains(p.id));
  }

  int get selectedCount => selectedIds.length;

  int get totalCopiesSelected {
    var total = 0;
    for (final p in selectedItems) {
      total += p.copies;
    }
    return total;
  }

  List<BarcodeLabelItem> get selectedItems {
    final items = <BarcodeLabelItem>[];
    for (final p in allProducts) {
      if (!selectedIds.contains(p.id)) continue;
      if (p.barcode == null || p.barcode!.trim().isEmpty) continue;
      items.add(
        BarcodeLabelItem.fromProduct(
          p,
          copies: copiesById[p.id] ?? settings.defaultCopies,
        ),
      );
    }
    return items;
  }

  BarcodeLabelsLoadedState copyWith({
    List<ProductItem>? allProducts,
    List<ProductItem>? filteredProducts,
    List<String>? categories,
    String? selectedCategory,
    String? searchQuery,
    Set<String>? selectedIds,
    Map<String, int>? copiesById,
    BarcodeSettings? settings,
    String? businessName,
    String? thermalPaperSize,
    bool? isProcessing,
    String? userMessage,
  }) {
    return BarcodeLabelsLoadedState(
      allProducts: allProducts ?? this.allProducts,
      filteredProducts: filteredProducts ?? this.filteredProducts,
      categories: categories ?? this.categories,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedIds: selectedIds ?? this.selectedIds,
      copiesById: copiesById ?? this.copiesById,
      settings: settings ?? this.settings,
      businessName: businessName ?? this.businessName,
      thermalPaperSize: thermalPaperSize ?? this.thermalPaperSize,
      isProcessing: isProcessing ?? this.isProcessing,
      userMessage: userMessage,
    );
  }

  @override
  List<Object?> get props => [
        allProducts,
        filteredProducts,
        categories,
        selectedCategory,
        searchQuery,
        selectedIds,
        copiesById,
        settings,
        businessName,
        thermalPaperSize,
        isProcessing,
        userMessage,
      ];
}

class BarcodeLabelsErrorState extends BarcodeLabelsState {
  final String message;

  const BarcodeLabelsErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
