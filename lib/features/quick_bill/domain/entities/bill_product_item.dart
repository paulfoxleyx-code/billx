import 'package:equatable/equatable.dart';
import '../../../../core/utils/quantity_formatter.dart';

/// Product item on the bill draft.
class BillProductItem extends Equatable {
  final String id;
  final String name;
  final int quantity;
  final int? quantityMilli;
  final double unitPrice;
  final bool isService;
  final int? durationMinutes;
  final String? unit;
  final String? hsnSac;
  final double? gstRate;

  const BillProductItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.quantityMilli,
    required this.unitPrice,
    this.isService = false,
    this.durationMinutes,
    this.unit,
    this.hsnSac,
    this.gstRate,
  });

  int get effectiveQuantityMilli =>
      quantityMilli ?? (quantity * QuantityFormatter.scale);

  double get effectiveQuantity =>
      QuantityFormatter.fromMilli(effectiveQuantityMilli);

  String get formattedQuantity =>
      QuantityFormatter.formatMilli(effectiveQuantityMilli);

  double get lineTotal => effectiveQuantity * unitPrice;

  BillProductItem copyWith({
    String? id,
    String? name,
    int? quantity,
    int? quantityMilli,
    bool clearQuantityMilli = false,
    double? unitPrice,
    bool? isService,
    int? durationMinutes,
    String? unit,
    String? hsnSac,
    double? gstRate,
  }) {
    return BillProductItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      quantityMilli:
          clearQuantityMilli ? null : (quantityMilli ?? this.quantityMilli),
      unitPrice: unitPrice ?? this.unitPrice,
      isService: isService ?? this.isService,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      unit: unit ?? this.unit,
      hsnSac: hsnSac ?? this.hsnSac,
      gstRate: gstRate ?? this.gstRate,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        quantity,
        quantityMilli,
        unitPrice,
        isService,
        durationMinutes,
        unit,
        hsnSac,
        gstRate,
      ];
}
