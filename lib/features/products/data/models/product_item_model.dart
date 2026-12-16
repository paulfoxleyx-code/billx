import '../../domain/entities/product_item.dart';

class ProductItemModel extends ProductItem {
  const ProductItemModel({
    required super.id,
    required super.name,
    required super.price,
    super.costPrice,
    required super.unit,
    required super.stockQuantity,
    super.stockMilli,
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
    super.lowStockThresholdMilli,
    super.maxStockLevel,
    super.shelfLocation,
    super.nearestExpiryDate,
    super.activeBatchCount = 0,
    super.hasExpiredBatch = false,
    super.archivedAt,
    super.barcode,
    super.barcodeType,
  });

  factory ProductItemModel.fromJson(Map<String, dynamic> json) {
    return ProductItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      costPrice: json['costPrice'] != null
          ? (json['costPrice'] as num).toDouble()
          : null,
      unit: json['unit'] as String,
      stockQuantity: json['stockQuantity'] as int,
      stockMilli: (json['stockMilli'] as num?)?.toInt(),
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
      lowStockThresholdMilli:
          (json['lowStockThresholdMilli'] as num?)?.toInt(),
      maxStockLevel: (json['maxStockLevel'] as num?)?.toInt(),
      shelfLocation: json['shelfLocation'] as String?,
      nearestExpiryDate: json['nearestExpiryDate'] != null
          ? DateTime.tryParse(json['nearestExpiryDate'] as String)
          : null,
      activeBatchCount: (json['activeBatchCount'] as num?)?.toInt() ?? 0,
      hasExpiredBatch: json['hasExpiredBatch'] as bool? ?? false,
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
      costPrice: entity.costPrice,
      unit: entity.unit,
      stockQuantity: entity.stockQuantity,
      stockMilli: entity.stockMilli,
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
      lowStockThresholdMilli: entity.lowStockThresholdMilli,
      maxStockLevel: entity.maxStockLevel,
      shelfLocation: entity.shelfLocation,
      nearestExpiryDate: entity.nearestExpiryDate,
      activeBatchCount: entity.activeBatchCount,
      hasExpiredBatch: entity.hasExpiredBatch,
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
      'costPrice': costPrice,
      'unit': unit,
      'stockQuantity': stockQuantity,
      'stockMilli': stockMilli,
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
      'lowStockThresholdMilli': lowStockThresholdMilli,
      'maxStockLevel': maxStockLevel,
      'shelfLocation': shelfLocation,
      'nearestExpiryDate': nearestExpiryDate?.toIso8601String(),
      'activeBatchCount': activeBatchCount,
      'hasExpiredBatch': hasExpiredBatch,
      'archivedAt': archivedAt?.toIso8601String(),
      'barcode': barcode,
      'barcodeType': barcodeType,
    };
  }
}
