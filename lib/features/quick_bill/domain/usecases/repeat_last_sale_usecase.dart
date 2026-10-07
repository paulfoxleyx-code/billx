import '../entities/quick_bill_draft.dart';
import '../repositories/quick_bill_repository.dart';

/// Use case to duplicate the last sale details into a new draft so the customer can order again.
class RepeatLastSaleUseCase {
  final QuickBillRepository repository;

  const RepeatLastSaleUseCase(this.repository);

  Future<QuickBillDraft> call([QuickBillDraft? sale]) async {
    final lastSale = sale ?? repository.getLastCompletedSale();
    final newNumber =
        'INV-2026-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';

    final repeated = QuickBillDraft(
      invoiceNumber: newNumber,
      date: DateTime.now(),
      customer: lastSale.customer,
      products: lastSale.products,
      paymentMethod: lastSale.paymentMethod,
      discount: lastSale.discount,
      gstPercentage: lastSale.gstPercentage,
    );

    return repository.setDraft(repeated);
  }
}
