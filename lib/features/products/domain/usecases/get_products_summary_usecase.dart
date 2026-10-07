import '../../../account/domain/entities/onboarding_preferences.dart';
import '../entities/products_summary.dart';
import '../repositories/products_repository.dart';

/// Use case to retrieve aggregated product valuation & counts.
/// Follows Single Responsibility Principle (SRP).
class GetProductsSummaryUseCase {
  final ProductsRepository repository;

  const GetProductsSummaryUseCase(this.repository);

  Future<ProductsSummary> call({
    BusinessType? businessType,
    String? category,
  }) {
    return repository.getProductsSummary(
      businessType: businessType,
      category: category,
    );
  }
}
