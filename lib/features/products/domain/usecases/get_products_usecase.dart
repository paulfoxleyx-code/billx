import '../../../account/domain/entities/onboarding_preferences.dart';
import '../entities/product_item.dart';
import '../repositories/products_repository.dart';

/// Use case to retrieve the products list.
/// Follows Single Responsibility Principle (SRP).
class GetProductsUseCase {
  final ProductsRepository repository;

  const GetProductsUseCase(this.repository);

  Future<List<ProductItem>> call({
    BusinessType? businessType,
    String? category,
  }) {
    return repository.getProducts(
      businessType: businessType,
      category: category,
    );
  }
}
