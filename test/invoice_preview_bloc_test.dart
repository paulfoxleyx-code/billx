import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/data/datasources/invoice_preview_mock_datasource.dart';
import 'package:billx/features/invoice_preview/presentation/bloc/invoice_preview_bloc.dart';
import 'package:billx/features/invoice_preview/presentation/bloc/invoice_preview_event.dart';
import 'package:billx/features/invoice_preview/presentation/bloc/invoice_preview_state.dart';
import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      invoicePreviewDataSourceParam: InvoicePreviewMockDataSource(
        initialInvoices: {'INV-2026-048': testInvoiceDetail048},
      ),
    );
  });

  group('InvoicePreviewBloc Tests', () {
    test('initial state is InvoicePreviewInitialState', () {
      final bloc = InvoicePreviewBloc(
        getInvoicePreviewUseCase: InjectionContainer.getInvoicePreviewUseCase,
        downloadInvoicePdfUseCase: InjectionContainer.downloadInvoicePdfUseCase,
        shareInvoiceUseCase: InjectionContainer.shareInvoiceUseCase,
      );
      expect(bloc.state, isA<InvoicePreviewInitialState>());
      bloc.close();
    });

    test('LoadInvoicePreviewEvent emits Loading and Loaded with exact Figma invoice details', () async {
      final bloc = InvoicePreviewBloc(
        getInvoicePreviewUseCase: InjectionContainer.getInvoicePreviewUseCase,
        downloadInvoicePdfUseCase: InjectionContainer.downloadInvoicePdfUseCase,
        shareInvoiceUseCase: InjectionContainer.shareInvoiceUseCase,
      );

      bloc.add(const LoadInvoicePreviewEvent('INV-2026-048'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<InvoicePreviewLoadingState>(),
          predicate<InvoicePreviewLoadedState>((state) {
            final inv = state.invoice;
            return inv.invoiceNumber == 'INV-2026-048' &&
                inv.issuer.name == 'Ananya Stores' &&
                inv.issuer.gstin == '32ABCDE1234F1Z5' &&
                inv.client.clientName == 'Kavya Traders' &&
                inv.items.length == 2 &&
                inv.items[0].name == 'A4 Copier Paper' &&
                inv.items[0].quantity == 5 &&
                inv.items[0].amount == 2000.0 &&
                inv.items[1].name == 'Ballpoint Pens' &&
                inv.items[1].quantity == 10 &&
                inv.items[1].amount == 1000.0 &&
                inv.subtotal == 3000.0 &&
                inv.gstAmount == 540.0 &&
                inv.total == 3540.0 &&
                inv.isPaid == true &&
                inv.paymentMethod == 'UPI';
          }),
        ]),
      );

      bloc.close();
    });

    test('DownloadInvoicePdfEvent toggles isDownloadingPdf and sets success message', () async {
      final bloc = InvoicePreviewBloc(
        getInvoicePreviewUseCase: InjectionContainer.getInvoicePreviewUseCase,
        downloadInvoicePdfUseCase: InjectionContainer.downloadInvoicePdfUseCase,
        shareInvoiceUseCase: InjectionContainer.shareInvoiceUseCase,
      );

      bloc.add(const LoadInvoicePreviewEvent('INV-2026-048'));
      await bloc.stream.firstWhere((s) => s is InvoicePreviewLoadedState);

      bloc.add(const DownloadInvoicePdfEvent('INV-2026-048'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<InvoicePreviewLoadedState>((s) => s.isDownloadingPdf == true),
          predicate<InvoicePreviewLoadedState>((s) =>
              s.isDownloadingPdf == false &&
              s.successActionMessage == 'PDF downloaded successfully!'),
        ]),
      );

      bloc.close();
    });

    test('ShareInvoicePreviewEvent toggles isSharing and sets success message', () async {
      final bloc = InvoicePreviewBloc(
        getInvoicePreviewUseCase: InjectionContainer.getInvoicePreviewUseCase,
        downloadInvoicePdfUseCase: InjectionContainer.downloadInvoicePdfUseCase,
        shareInvoiceUseCase: InjectionContainer.shareInvoiceUseCase,
      );

      bloc.add(const LoadInvoicePreviewEvent('INV-2026-048'));
      await bloc.stream.firstWhere((s) => s is InvoicePreviewLoadedState);

      bloc.add(const ShareInvoicePreviewEvent('INV-2026-048'));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<InvoicePreviewLoadedState>((s) => s.isSharing == true),
          predicate<InvoicePreviewLoadedState>((s) =>
              s.isSharing == false &&
              s.successActionMessage == 'Invoice shared successfully!'),
        ]),
      );

      bloc.close();
    });
  });
}
