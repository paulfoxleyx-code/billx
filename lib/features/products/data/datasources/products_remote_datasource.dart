import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../models/product_item_model.dart';
import '../models/products_summary_model.dart';
import 'products_mock_datasource.dart';

/// Clean Architecture Remote DataSource for Products feature.
/// Communicates with Node.js/Express backend via [DioClient] with automatic JWT Bearer authentication.
class ProductsRemoteDataSource implements ProductsDataSource {
  final DioClient dioClient;
  final ProductsMockDataSource? fallbackMock;

  ProductsRemoteDataSource({
    required this.dioClient,
    this.fallbackMock,
  });

  @override
  Future<void> addProduct(ProductItemModel product) async {
    try {
      final response = await dioClient.post(
        ApiEndpoints.products,
        data: product.toJson(),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        if (fallbackMock != null) {
          await fallbackMock!.addProduct(product);
        }
        return;
      }
    } catch (_) {
      if (fallbackMock != null) {
        await fallbackMock!.addProduct(product);
        return;
      }
      rethrow;
    }
  }

  @override
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  }) async {
    try {
      final response = await dioClient.get(ApiEndpoints.products);
      if (response.statusCode == 200 && response.data != null) {
        final list = response.data['data'] as List<dynamic>?;
        if (list != null && list.isNotEmpty) {
          return list
              .map((e) => ProductItemModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (_) {}

    if (fallbackMock != null) {
      return fallbackMock!.getProducts(
        businessType: businessType,
        category: category,
      );
    }
    return [];
  }

  @override
  Future<ProductsSummaryModel> getProductsSummary({
    BusinessType? businessType,
    String? category,
  }) async {
    try {
      final response = await dioClient.get(ApiEndpoints.products);
      if (response.statusCode == 200 && response.data != null) {
        final summary = response.data['summary'] as Map<String, dynamic>?;
        if (summary != null) {
          final rawCounts = summary['categoryCounts'] as Map<String, dynamic>?;
          final counts = rawCounts?.map(
                (k, v) => MapEntry(k, (v as num).toInt()),
              ) ??
              {'All': (summary['totalProducts'] as num?)?.toInt() ?? 0};
          return ProductsSummaryModel(
            totalStockValue: (summary['totalInventoryValue'] as num?)?.toDouble() ?? 0.0,
            totalProductsCount: (summary['totalProducts'] as num?)?.toInt() ?? 0,
            categoryCounts: counts,
          );
        }
      }
    } catch (_) {}

    if (fallbackMock != null) {
      return fallbackMock!.getProductsSummary(
        businessType: businessType,
        category: category,
      );
    }
    return const ProductsSummaryModel(
      totalStockValue: 0.0,
      totalProductsCount: 0,
      categoryCounts: {'All': 0},
    );
  }

  @override
  Future<void> deleteProduct(String productId) async {
    try {
      await dioClient.delete('${ApiEndpoints.products}/$productId');
    } catch (_) {}
    if (fallbackMock != null) {
      await fallbackMock!.deleteProduct(productId);
    }
  }

  @override
  Future<void> updateProduct(ProductItemModel product) async {
    if (fallbackMock != null) {
      await fallbackMock!.updateProduct(product);
    }
  }
}
