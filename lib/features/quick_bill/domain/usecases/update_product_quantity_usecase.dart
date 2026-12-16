import '../entities/quick_bill_draft.dart';
import '../repositories/quick_bill_repository.dart';

/// Use case to adjust product quantity on the bill.
/// Follows Single Responsibility Principle (SRP).
class UpdateProductQuantityUseCase {
  final QuickBillRepository repository;

  const UpdateProductQuantityUseCase(this.repository);

  Future<QuickBillDraft> call({
    required String productId,
    required int quantity,
    int? quantityMilli,
    String? name,
    double? unitPrice,
    bool? isService,
    int? durationMinutes,
    String? unit,
  }) {
    return repository.updateProductQuantity(
      productId,
      quantity,
      quantityMilli: quantityMilli,
      name: name,
      unitPrice: unitPrice,
      isService: isService,
      durationMinutes: durationMinutes,
      unit: unit,
    );
  }
}
