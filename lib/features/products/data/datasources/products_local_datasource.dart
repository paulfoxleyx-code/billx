import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../models/product_item_model.dart';
import '../models/products_summary_model.dart';
import 'products_mock_datasource.dart';

/// Drift SQLite-backed [ProductsDataSource] for durable offline storage.
///
/// Core columns persist in Drift [Products] table (`schemaVersion == 1`).
/// Supplemental v1 fields (`isService`, `subCategory`, `durationMinutes`,
/// `specialist`, `mrp`, `description`, `itemCode`, `iconEmoji`, `imagePath`)
/// persist in `SharedPreferences` until Phase 2 migrates them into SQLite columns.
class ProductsLocalDataSource implements ProductsDataSource {
  static const String _keyExtras = 'billx_products_extra_v1';

  final AppDatabase database;
  final SharedPreferences? sharedPreferences;

  Map<String, Map<String, dynamic>> _memoryExtras = {};

  ProductsLocalDataSource({
    required this.database,
    this.sharedPreferences,
  });

  Future<SharedPreferences?> _getPrefs() async {
    if (sharedPreferences != null) return sharedPreferences;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, Map<String, dynamic>>> _loadExtras() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryExtras;
    final raw = prefs.getString(_keyExtras);
    if (raw == null || raw.isEmpty) return _memoryExtras;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _memoryExtras = decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (_) {}
    return _memoryExtras;
  }

  Future<void> _saveExtras(Map<String, Map<String, dynamic>> extras) async {
    _memoryExtras = extras;
    final prefs = await _getPrefs();
    await prefs?.setString(_keyExtras, jsonEncode(extras));
  }

  Map<String, dynamic> _extractExtras(ProductItemModel p) => {
        'isService': p.isService,
        'subCategory': p.subCategory,
        'durationMinutes': p.durationMinutes,
        'specialist': p.specialist,
        'mrp': p.mrp,
        'description': p.description,
        'itemCode': p.itemCode,
        'iconEmoji': p.iconEmoji,
        'imagePath': p.imagePath,
      };

  ProductItemModel _rowToModel(
    ProductEntry row,
    Map<String, dynamic>? extra,
  ) {
    return ProductItemModel(
      id: row.id,
      name: row.name,
      price: row.price,
      unit: row.unit,
      stockQuantity: row.stockQuantity,
      category: row.category,
      gstRate: row.gstRate,
      isService: extra?['isService'] as bool? ?? false,
      subCategory: extra?['subCategory'] as String?,
      durationMinutes: extra?['durationMinutes'] as int?,
      specialist: extra?['specialist'] as String?,
      mrp: (extra?['mrp'] as num?)?.toDouble(),
      description: extra?['description'] as String?,
      itemCode: extra?['itemCode'] as String?,
      iconEmoji: extra?['iconEmoji'] as String?,
      imagePath: extra?['imagePath'] as String?,
    );
  }

  ProductsCompanion _modelToCompanion(ProductItemModel p) {
    return ProductsCompanion(
      id: drift.Value(p.id),
      name: drift.Value(p.name),
      price: drift.Value(p.price),
      unit: drift.Value(p.unit),
      stockQuantity: drift.Value(p.stockQuantity),
      category: drift.Value(p.category),
      gstRate: drift.Value(p.gstRate),
    );
  }

  bool _matchesCategoryFilter(
    ProductItemModel p, {
    BusinessType? businessType,
    String? category,
  }) {
    if (category == null || category.trim().isEmpty || category.trim() == 'All') {
      return true;
    }
    final catKey = category.toLowerCase().trim();
    if (p.category.toLowerCase().trim() == catKey) return true;
    if ((p.subCategory?.toLowerCase().trim() ?? '') == catKey) return true;
    if (businessType == BusinessType.services && p.isService) return true;
    return false;
  }

  @override
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  }) async {
    final rows = await database.getAllProducts();
    final extras = await _loadExtras();
    final models = rows
        .map((r) => _rowToModel(r, extras[r.id]))
        .where(
          (p) => _matchesCategoryFilter(
            p,
            businessType: businessType,
            category: category,
          ),
        )
        .toList();
    return List.unmodifiable(models);
  }

  @override
  Future<ProductsSummaryModel> getProductsSummary({
    BusinessType? businessType,
    String? category,
  }) async {
    final items = await getProducts(
      businessType: businessType,
      category: category,
    );
    double totalStock = 0.0;
    final Map<String, int> counts = {'All': items.length};

    for (final p in items) {
      if (!p.isService) {
        totalStock += p.price * p.stockQuantity;
      }
      final sub = p.subCategory ?? p.category;
      if (sub.isNotEmpty) {
        counts[sub] = (counts[sub] ?? 0) + 1;
      }
    }

    return ProductsSummaryModel(
      totalStockValue: totalStock,
      totalProductsCount: items.length,
      categoryCounts: counts,
    );
  }

  @override
  Future<void> addProduct(ProductItemModel product) async {
    await database.insertProduct(_modelToCompanion(product));
    final extras = await _loadExtras();
    extras[product.id] = _extractExtras(product);
    await _saveExtras(extras);
  }

  @override
  Future<void> updateProduct(ProductItemModel product) async {
    await database.insertProduct(_modelToCompanion(product));
    final extras = await _loadExtras();
    extras[product.id] = _extractExtras(product);
    await _saveExtras(extras);
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await database.deleteProductById(productId);
    final extras = await _loadExtras();
    if (extras.remove(productId) != null) {
      await _saveExtras(extras);
    }
  }
}
