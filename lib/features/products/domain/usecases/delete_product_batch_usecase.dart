import '../repositories/products_repository.dart';

class DeleteProductBatchUseCase {
  final ProductsRepository repository;

  const DeleteProductBatchUseCase(this.repository);

  Future<void> call(String batchId) {
    return repository.deleteProductBatch(batchId);
  }
}
