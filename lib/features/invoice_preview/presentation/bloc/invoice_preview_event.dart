import 'package:equatable/equatable.dart';

abstract class InvoicePreviewEvent extends Equatable {
  const InvoicePreviewEvent();

  @override
  List<Object?> get props => [];
}

class LoadInvoicePreviewEvent extends InvoicePreviewEvent {
  final String invoiceNumber;

  const LoadInvoicePreviewEvent(this.invoiceNumber);

  @override
  List<Object?> get props => [invoiceNumber];
}

class DownloadInvoicePdfEvent extends InvoicePreviewEvent {
  final String invoiceNumber;

  const DownloadInvoicePdfEvent(this.invoiceNumber);

  @override
  List<Object?> get props => [invoiceNumber];
}

class ShareInvoicePreviewEvent extends InvoicePreviewEvent {
  final String invoiceNumber;

  const ShareInvoicePreviewEvent(this.invoiceNumber);

  @override
  List<Object?> get props => [invoiceNumber];
}
