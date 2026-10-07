import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/download_invoice_pdf_usecase.dart';
import '../../domain/usecases/get_invoice_preview_usecase.dart';
import '../../domain/usecases/share_invoice_usecase.dart';
import 'invoice_preview_event.dart';
import 'invoice_preview_state.dart';

class InvoicePreviewBloc
    extends Bloc<InvoicePreviewEvent, InvoicePreviewState> {
  final GetInvoicePreviewUseCase getInvoicePreviewUseCase;
  final DownloadInvoicePdfUseCase downloadInvoicePdfUseCase;
  final ShareInvoiceUseCase shareInvoiceUseCase;

  InvoicePreviewBloc({
    required this.getInvoicePreviewUseCase,
    required this.downloadInvoicePdfUseCase,
    required this.shareInvoiceUseCase,
  }) : super(const InvoicePreviewInitialState()) {
    on<LoadInvoicePreviewEvent>(_onLoadInvoicePreview);
    on<DownloadInvoicePdfEvent>(_onDownloadInvoicePdf);
    on<ShareInvoicePreviewEvent>(_onShareInvoice);
  }

  Future<void> _onLoadInvoicePreview(
    LoadInvoicePreviewEvent event,
    Emitter<InvoicePreviewState> emit,
  ) async {
    emit(const InvoicePreviewLoadingState());
    try {
      final invoice = await getInvoicePreviewUseCase(event.invoiceNumber);
      emit(InvoicePreviewLoadedState(invoice: invoice));
    } catch (e) {
      emit(InvoicePreviewErrorState(e.toString()));
    }
  }

  Future<void> _onDownloadInvoicePdf(
    DownloadInvoicePdfEvent event,
    Emitter<InvoicePreviewState> emit,
  ) async {
    if (state is InvoicePreviewLoadedState) {
      final current = state as InvoicePreviewLoadedState;
      emit(current.copyWith(isDownloadingPdf: true));
      try {
        await downloadInvoicePdfUseCase(event.invoiceNumber);
        emit(current.copyWith(
          isDownloadingPdf: false,
          successActionMessage: 'PDF downloaded successfully!',
        ));
      } catch (e) {
        emit(current.copyWith(isDownloadingPdf: false));
      }
    }
  }

  Future<void> _onShareInvoice(
    ShareInvoicePreviewEvent event,
    Emitter<InvoicePreviewState> emit,
  ) async {
    if (state is InvoicePreviewLoadedState) {
      final current = state as InvoicePreviewLoadedState;
      emit(current.copyWith(isSharing: true));
      try {
        await shareInvoiceUseCase(event.invoiceNumber);
        emit(current.copyWith(
          isSharing: false,
          successActionMessage: 'Invoice shared successfully!',
        ));
      } catch (e) {
        emit(current.copyWith(isSharing: false));
      }
    }
  }
}
