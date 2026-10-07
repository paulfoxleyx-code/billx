import '../entities/product_item.dart';
import '../repositories/products_repository.dart';

/// Use case to update an existing product item in the catalogue.
/// Follows Single Responsibility Principle (SRP).
class UpdateProductUseCase {
  final ProductsRepository repository;

  const UpdateProductUseCase(this.repository);

  Future<void> call(ProductItem product) {
    return repository.updateProduct(product);
  }
}
