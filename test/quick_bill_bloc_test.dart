import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:billx/features/quick_bill/domain/entities/customer_selection.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_event.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_state.dart';
import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      quickBillDataSourceParam: QuickBillMockDataSource(
        initialLastSale: testLastSale,
      ),
    );
  });

  tearDown(() {});

  group('QuickBillBloc Tests', () {
    test('initial state is QuickBillInitialState', () {
      final bloc = InjectionContainer.createQuickBillBloc();
      expect(bloc.state, isA<QuickBillInitialState>());
      bloc.close();
    });

    test('LoadQuickBillEvent emits Loading and Loaded with correct initial draft', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<QuickBillLoadingState>(),
          predicate<QuickBillLoadedState>((state) {
            return state.draft.invoiceNumber.startsWith('INV-') &&
                state.draft.customer.name == 'Walk-in Customer' &&
                state.draft.products.isEmpty &&
                state.draft.paymentMethod == PaymentMethodType.cash &&
                state.draft.subtotal == 0.0;
          }),
        ]),
      );

      bloc.close();
    });

    test('SelectPaymentMethodEvent updates payment method in draft', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

      bloc.add(const SelectPaymentMethodEvent(PaymentMethodType.upi));

      await expectLater(
        bloc.stream,
        emits(predicate<QuickBillLoadedState>((state) {
          return state.draft.paymentMethod == PaymentMethodType.upi;
        })),
      );

      bloc.close();
    });

    test('ChangeProductQuantityEvent updates quantity and recalculates totals', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());
      final loaded = await bloc.stream.firstWhere((s) => s is QuickBillLoadedState) as QuickBillLoadedState;
      final initialTotal = loaded.draft.grandTotal;

      // Add product item
      bloc.add(const ChangeProductQuantityEvent(
        productId: 'prod_1',
        quantity: 2,
        productName: 'A4 Paper',
        unitPrice: 400.0,
      ));

      await expectLater(
        bloc.stream,
        emits(predicate<QuickBillLoadedState>((state) {
          final updatedProduct = state.draft.products.firstWhere((p) => p.id == 'prod_1');
          return updatedProduct.quantity == 2 &&
              state.draft.grandTotal > initialTotal;
        })),
      );

      bloc.close();
    });

    test('SaveAndShareBillEvent sets isSaving and then isSavedSuccessfully', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

      bloc.add(const SaveAndShareBillEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<QuickBillLoadedState>((state) => state.isSaving == true),
          predicate<QuickBillLoadedState>((state) =>
              state.isSaving == false && state.isSavedSuccessfully == true),
        ]),
      );

      bloc.close();
    });

    test('SelectCustomerEvent updates customer in bill draft', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

      const newCustomer = CustomerSelection(
        id: 'party_1',
        name: 'Kavya Traders',
        description: '+91 98765 43210',
        isWalkIn: false,
      );

      bloc.add(const SelectCustomerEvent(newCustomer));

      await expectLater(
        bloc.stream,
        emits(predicate<QuickBillLoadedState>((state) {
          return state.draft.customer.name == 'Kavya Traders' &&
              state.draft.customer.description == '+91 98765 43210' &&
              state.draft.customer.isWalkIn == false;
        })),
      );

      bloc.close();
    });

    test('RepeatLastSaleEvent sets draft with customer and products from last completed sale', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
        repeatLastSaleUseCase: InjectionContainer.repeatLastSaleUseCase,
      );

      bloc.add(const RepeatLastSaleEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<QuickBillLoadingState>(),
          predicate<QuickBillLoadedState>((state) {
            return state.draft.customer.name == 'Kavya Traders' &&
                state.draft.products.isNotEmpty &&
                state.draft.products.first.name == 'A4 Copier Paper' &&
                state.draft.products.first.quantity == 5;
          }),
        ]),
      );

      bloc.close();
    });

    test('SaveAndShareBillEvent clears selected products from the draft for the next bill', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

      // Add a product item
      bloc.add(const ChangeProductQuantityEvent(
        productId: 'prod_orange',
        quantity: 1,
        productName: 'Nagpur Sweet Orange',
        unitPrice: 80.0,
      ));
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState && s.draft.products.isNotEmpty);

      // Collect payment / Save & share bill
      bloc.add(const SaveAndShareBillEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<QuickBillLoadedState>((state) => state.isSaving == true),
          predicate<QuickBillLoadedState>((state) =>
              state.isSaving == false &&
              state.isSavedSuccessfully == true &&
              state.draft.products.isEmpty),
        ]),
      );

      bloc.close();
    });

    test('ResetQuickBillEvent clears products and returns empty draft', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

      // Add a product item
      bloc.add(const ChangeProductQuantityEvent(
        productId: 'prod_orange',
        quantity: 3,
        productName: 'Nagpur Sweet Orange',
        unitPrice: 80.0,
      ));
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState && s.draft.products.isNotEmpty);

      // Reset
      bloc.add(const ResetQuickBillEvent());

      await expectLater(
        bloc.stream,
        emits(predicate<QuickBillLoadedState>((state) {
          return state.draft.products.isEmpty;
        })),
      );

      bloc.close();
    });

    test('Double tap on SaveAndShareBillEvent saves only once until draft is modified', () async {
      final bloc = QuickBillBloc(
        getQuickBillDraftUseCase: InjectionContainer.getQuickBillDraftUseCase,
        updatePaymentMethodUseCase: InjectionContainer.updatePaymentMethodUseCase,
        updateProductQuantityUseCase: InjectionContainer.updateProductQuantityUseCase,
        saveBillDraftUseCase: InjectionContainer.saveBillDraftUseCase,
      );

      bloc.add(const LoadQuickBillEvent());
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

      bloc.add(const ChangeProductQuantityEvent(
        productId: 'prod_orange',
        quantity: 2,
        productName: 'Nagpur Sweet Orange',
        unitPrice: 80.0,
      ));
      await bloc.stream.firstWhere(
        (s) => s is QuickBillLoadedState && s.draft.products.isNotEmpty,
      );

      final emitted = <QuickBillLoadedState>[];
      final sub = bloc.stream.listen((s) {
        if (s is QuickBillLoadedState) emitted.add(s);
      });

      // Double tap SaveAndShareBillEvent back-to-back
      bloc.add(const SaveAndShareBillEvent());
      bloc.add(const SaveAndShareBillEvent());
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(emitted.where((s) => s.isSaving).length, 1);
      expect(emitted.where((s) => s.isSavedSuccessfully).length, 1);

      // Adding another product unlocks saving for the next bill
      bloc.add(const ChangeProductQuantityEvent(
        productId: 'prod_orange',
        quantity: 1,
        productName: 'Nagpur Sweet Orange',
        unitPrice: 80.0,
      ));
      await bloc.stream.firstWhere(
        (s) => s is QuickBillLoadedState && !s.isSavedSuccessfully,
      );

      bloc.add(const SaveAndShareBillEvent());
      await bloc.stream.firstWhere(
        (s) => s is QuickBillLoadedState && s.isSavedSuccessfully,
      );

      expect(emitted.where((s) => s.isSaving).length, 2);

      await sub.cancel();
      await bloc.close();
    });
  });
}
