import 'package:equatable/equatable.dart';

/// Product item on the bill draft.
class BillProductItem extends Equatable {
  final String id;
  final String name;
  final int quantity;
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
    required this.unitPrice,
    this.isService = false,
    this.durationMinutes,
    this.unit,
    this.hsnSac,
    this.gstRate,
  });

  double get lineTotal => quantity * unitPrice;

  BillProductItem copyWith({
    String? id,
    String? name,
    int? quantity,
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
        unitPrice,
        isService,
        durationMinutes,
        unit,
        hsnSac,
        gstRate,
      ];
}
