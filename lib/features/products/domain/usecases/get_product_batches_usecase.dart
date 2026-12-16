import '../entities/product_batch_item.dart';
import '../repositories/products_repository.dart';

class GetProductBatchesUseCase {
  final ProductsRepository repository;

  const GetProductBatchesUseCase(this.repository);

  Future<List<ProductBatchItem>> call(String productId) {
    return repository.getBatchesForProduct(productId);
  }
}
