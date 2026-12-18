import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/product_excel_import.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../pages/excel_product_import_page.dart';
import '../widgets/excel_import_history_sheet.dart';

/// Shared navigation + BLoC reload + Undo SnackBar coordinator for Excel
/// product imports across [ProductsPage], [EmptyProductsPage], and
/// [SetupCompletePage].
class ProductExcelImportCoordinator {
  const ProductExcelImportCoordinator._();

  static ProductsBloc? _tryReadProductsBloc(BuildContext context) {
    try {
      return context.read<ProductsBloc>();
    } catch (_) {
      return null;
    }
  }

  static void _reloadProducts(ProductsBloc? bloc) {
    if (bloc != null && !bloc.isClosed) {
      bloc.add(const LoadProductsEvent());
    }
  }

  static Future<ProductImportResult?> openImportPage(
    BuildContext context, {
    bool? isServiceOverride,
    String? defaultCategoryOverride,
    VoidCallback? onAfterChange,
  }) async {
    final navigator = Navigator.maybeOf(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final productsBloc = _tryReadProductsBloc(context);

    final result = await (navigator ?? Navigator.of(context))
        .push<ProductImportResult>(
      MaterialPageRoute(
        builder: (_) => ExcelProductImportPage(
          isServiceOverride: isServiceOverride,
          defaultCategoryOverride: defaultCategoryOverride,
          onImportReverted: () {
            _reloadProducts(productsBloc);
            onAfterChange?.call();
          },
        ),
      ),
    );

    if (result != null && result.totalImported > 0) {
      _reloadProducts(productsBloc);
      onAfterChange?.call();

      final isService = isServiceOverride ?? false;
      final itemWord = isService
          ? (result.totalImported == 1 ? 'service' : 'services')
          : (result.totalImported == 1 ? 'product' : 'products');
      final batch = result.batch;

      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${result.totalImported} $itemWord from "${batch?.fileName ?? 'Excel'}".',
          ),
          backgroundColor: AppColors.primaryBlue,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          action: batch == null
              ? null
              : SnackBarAction(
                  label: 'Undo',
                  textColor: Colors.white,
                  onPressed: () async {
                    final dialogContext =
                        (navigator != null && navigator.mounted)
                            ? navigator.context
                            : (context.mounted ? context : null);
                    if (dialogContext == null) return;
                    final reverted =
                        await ExcelImportHistorySheet.confirmAndUndoBatch(
                      dialogContext,
                      batch: batch,
                      isService: isService,
                    );
                    if (reverted) {
                      _reloadProducts(productsBloc);
                      onAfterChange?.call();
                    }
                  },
                ),
        ),
      );
    }

    return result;
  }

  static Future<void> openImportHistory(
    BuildContext context, {
    bool isService = false,
    VoidCallback? onAfterChange,
  }) async {
    final productsBloc = _tryReadProductsBloc(context);
    await ExcelImportHistorySheet.show(
      context,
      isService: isService,
      onImportReverted: () {
        _reloadProducts(productsBloc);
        onAfterChange?.call();
      },
    );
  }
}
