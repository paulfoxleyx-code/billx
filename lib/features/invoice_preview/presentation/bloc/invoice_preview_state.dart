import 'package:equatable/equatable.dart';
import '../../domain/entities/invoice_detail.dart';

abstract class InvoicePreviewState extends Equatable {
  const InvoicePreviewState();

  @override
  List<Object?> get props => [];
}

class InvoicePreviewInitialState extends InvoicePreviewState {
  const InvoicePreviewInitialState();
}

class InvoicePreviewLoadingState extends InvoicePreviewState {
  const InvoicePreviewLoadingState();
}

class InvoicePreviewLoadedState extends InvoicePreviewState {
  final InvoiceDetail invoice;
  final bool isDownloadingPdf;
  final bool isSharing;
  final String? successActionMessage;

  const InvoicePreviewLoadedState({
    required this.invoice,
    this.isDownloadingPdf = false,
    this.isSharing = false,
    this.successActionMessage,
  });

  InvoicePreviewLoadedState copyWith({
    InvoiceDetail? invoice,
    bool? isDownloadingPdf,
    bool? isSharing,
    String? successActionMessage,
  }) {
    return InvoicePreviewLoadedState(
      invoice: invoice ?? this.invoice,
      isDownloadingPdf: isDownloadingPdf ?? this.isDownloadingPdf,
      isSharing: isSharing ?? this.isSharing,
      successActionMessage: successActionMessage,
    );
  }

  @override
  List<Object?> get props => [
        invoice,
        isDownloadingPdf,
        isSharing,
        successActionMessage,
      ];
}

class InvoicePreviewErrorState extends InvoicePreviewState {
  final String message;

  const InvoicePreviewErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
