import '../entities/stock_movement_item.dart';
import '../repositories/products_repository.dart';

class GetStockMovementsUseCase {
  final ProductsRepository repository;

  const GetStockMovementsUseCase(this.repository);

  Future<List<StockMovementItem>> call(String productId) {
    return repository.getStockMovements(productId);
  }
}
