/// Request model for updating printing mode and billing preferences (Step 2 of Onboarding).
/// Endpoint: PUT /api/v1/account/printing-billing
class UpdatePrintingBillingRequestModel {
  final String billingType; // 'invoice' | 'thermal' | 'both'
  final String paperSize; // '58mm' | '80mm'
  final String printerInterface; // 'bluetooth' | 'usb' | 'network'
  final bool printGstBreakdown;
  final bool printQrCode;
  final int printCopies;
  final String receiptFooter;
  final String invoiceLayout; // 'Classic' | 'Compact' | 'Modern Branded'
  final String thermalLayout; // 'Standard' | 'Compact' | 'Detailed Tax'

  const UpdatePrintingBillingRequestModel({
    required this.billingType,
    this.paperSize = '80mm',
    this.printerInterface = 'bluetooth',
    this.printGstBreakdown = true,
    this.printQrCode = true,
    this.printCopies = 1,
    this.receiptFooter = '',
    this.invoiceLayout = 'Classic',
    this.thermalLayout = 'Standard',
  });

  Map<String, dynamic> toJson() => {
    'billingType': billingType,
    'paperSize': paperSize,
    'printerInterface': printerInterface,
    'printGstBreakdown': printGstBreakdown,
    'printQrCode': printQrCode,
    'printCopies': printCopies,
    'receiptFooter': receiptFooter.trim(),
    'invoiceLayout': invoiceLayout,
    'thermalLayout': thermalLayout,
  };

  factory UpdatePrintingBillingRequestModel.fromJson(Map<String, dynamic> json) =>
      UpdatePrintingBillingRequestModel(
        billingType: json['billingType'] as String? ?? 'both',
        paperSize: json['paperSize'] as String? ?? '80mm',
        printerInterface: json['printerInterface'] as String? ?? 'bluetooth',
        printGstBreakdown: json['printGstBreakdown'] as bool? ?? true,
        printQrCode: json['printQrCode'] as bool? ?? true,
        printCopies: (json['printCopies'] as num?)?.toInt() ?? 1,
        receiptFooter: json['receiptFooter'] as String? ?? '',
        invoiceLayout: json['invoiceLayout'] as String? ?? 'Classic',
        thermalLayout: json['thermalLayout'] as String? ?? 'Standard',
      );
}
