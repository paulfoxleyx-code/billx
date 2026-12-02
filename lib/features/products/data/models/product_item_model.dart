import '../../domain/entities/product_item.dart';

class ProductItemModel extends ProductItem {
  const ProductItemModel({
    required super.id,
    required super.name,
    required super.price,
    required super.unit,
    required super.stockQuantity,
    required super.category,
    super.gstRate = 18.0,
    super.isService = false,
    super.subCategory,
    super.durationMinutes,
    super.specialist,
    super.mrp,
    super.description,
    super.itemCode,
    super.iconEmoji,
    super.imagePath,
    super.hsnSac,
    super.lowStockThreshold = 5,
    super.archivedAt,
    super.barcode,
    super.barcodeType,
  });

  factory ProductItemModel.fromJson(Map<String, dynamic> json) {
    return ProductItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      unit: json['unit'] as String,
      stockQuantity: json['stockQuantity'] as int,
      category: json['category'] as String,
      gstRate: json['gstRate'] != null ? (json['gstRate'] as num).toDouble() : 18.0,
      isService: json['isService'] as bool? ?? false,
      subCategory: json['subCategory'] as String?,
      durationMinutes: json['durationMinutes'] as int?,
      specialist: json['specialist'] as String?,
      mrp: json['mrp'] != null ? (json['mrp'] as num).toDouble() : null,
      description: json['description'] as String?,
      itemCode: json['itemCode'] as String?,
      iconEmoji: json['iconEmoji'] as String?,
      imagePath: json['imagePath'] as String?,
      hsnSac: json['hsnSac'] as String?,
      lowStockThreshold: json['lowStockThreshold'] as int? ?? 5,
      archivedAt: json['archivedAt'] != null
          ? DateTime.tryParse(json['archivedAt'] as String)
          : null,
      barcode: json['barcode'] as String?,
      barcodeType: json['barcodeType'] as String?,
    );
  }

  factory ProductItemModel.fromEntity(ProductItem entity) {
    return ProductItemModel(
      id: entity.id,
      name: entity.name,
      price: entity.price,
      unit: entity.unit,
      stockQuantity: entity.stockQuantity,
      category: entity.category,
      gstRate: entity.gstRate,
      isService: entity.isService,
      subCategory: entity.subCategory,
      durationMinutes: entity.durationMinutes,
      specialist: entity.specialist,
      mrp: entity.mrp,
      description: entity.description,
      itemCode: entity.itemCode,
      iconEmoji: entity.iconEmoji,
      imagePath: entity.imagePath,
      hsnSac: entity.hsnSac,
      lowStockThreshold: entity.lowStockThreshold,
      archivedAt: entity.archivedAt,
      barcode: entity.barcode,
      barcodeType: entity.barcodeType,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'unit': unit,
      'stockQuantity': stockQuantity,
      'category': category,
      'gstRate': gstRate,
      'isService': isService,
      'subCategory': subCategory,
      'durationMinutes': durationMinutes,
      'specialist': specialist,
      'mrp': mrp,
      'description': description,
      'itemCode': itemCode,
      'iconEmoji': iconEmoji,
      'imagePath': imagePath,
      'hsnSac': hsnSac,
      'lowStockThreshold': lowStockThreshold,
      'archivedAt': archivedAt?.toIso8601String(),
      'barcode': barcode,
      'barcodeType': barcodeType,
    };
  }
}
