import '../repositories/products_repository.dart';

/// Use case to remove a product item from inventory.
/// Follows Single Responsibility Principle (SRP).
class DeleteProductUseCase {
  final ProductsRepository repository;

  const DeleteProductUseCase(this.repository);

  Future<void> call(String productId) {
    return repository.deleteProduct(productId);
  }
}
