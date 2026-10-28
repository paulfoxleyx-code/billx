import '../entities/product_item.dart';
import '../repositories/products_repository.dart';

class AddProductUseCase {
  final ProductsRepository repository;

  const AddProductUseCase(this.repository);

  Future<void> call(ProductItem product) {
    return repository.addProduct(product);
  }
}
