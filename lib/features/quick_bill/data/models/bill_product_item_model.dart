import '../../domain/entities/bill_product_item.dart';

class BillProductItemModel extends BillProductItem {
  const BillProductItemModel({
    required super.id,
    required super.name,
    required super.quantity,
    required super.unitPrice,
    super.isService = false,
    super.durationMinutes,
    super.unit,
    super.hsnSac,
    super.gstRate,
  });

  factory BillProductItemModel.fromJson(Map<String, dynamic> json) {
    return BillProductItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: json['quantity'] as int,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      isService: json['isService'] as bool? ?? false,
      durationMinutes: json['durationMinutes'] as int?,
      unit: json['unit'] as String?,
      hsnSac: json['hsnSac'] as String?,
      gstRate: (json['gstRate'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'isService': isService,
      'durationMinutes': durationMinutes,
      'unit': unit,
      'hsnSac': hsnSac,
      'gstRate': gstRate,
    };
  }
}
