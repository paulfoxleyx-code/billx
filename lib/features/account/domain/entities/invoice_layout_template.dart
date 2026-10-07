import 'package:equatable/equatable.dart';

/// Domain entity representing available Invoice Layout Templates in BillX.
class InvoiceLayoutTemplate extends Equatable {
  final String id; // 'Classic', 'Compact', 'Modern Branded'
  final String title;
  final String description;
  final bool isRecommended;
  final String badge;

  const InvoiceLayoutTemplate({
    required this.id,
    required this.title,
    required this.description,
    this.isRecommended = false,
    this.badge = 'FREE',
  });

  static const List<InvoiceLayoutTemplate> defaultTemplates = [
    InvoiceLayoutTemplate(
      id: 'Classic',
      title: 'Classic (Recommended)',
      description:
          'Standard single-column business invoice. Clean, highly professional, and easy to read. Preferred by Kerala local distributors.',
      isRecommended: true,
    ),
    InvoiceLayoutTemplate(
      id: 'Compact',
      title: 'Compact',
      description:
          'Reduced heights and compact line spacing. Ideal for receipts with 10+ retail items to fit on a single page.',
    ),
    InvoiceLayoutTemplate(
      id: 'Modern Branded',
      title: 'Modern Branded',
      description:
          'Stately header layout displaying a high-contrast corporate theme with prominent GST and UPI placement.',
    ),
  ];

  static InvoiceLayoutTemplate getById(String id) {
    return defaultTemplates.firstWhere(
      (t) => t.id.toLowerCase() == id.toLowerCase(),
      orElse: () => defaultTemplates.first,
    );
  }

  @override
  List<Object?> get props => [id, title, description, isRecommended, badge];
}
