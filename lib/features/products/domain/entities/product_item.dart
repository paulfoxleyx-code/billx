import 'package:equatable/equatable.dart';
import '../../../../core/utils/quantity_formatter.dart';

/// Represents a product or service catalogue item with price, unit, and inventory/duration.
class ProductItem extends Equatable {
  final String id;
  final String name;
  final double price;
  final double? costPrice;
  final String unit; // e.g. 'pack', 'box', 'piece', 'roll', 'kg', 'litre', 'session'
  final int stockQuantity;
  final int? stockMilli;
  final String category; // e.g. 'Stationery', 'Paper', 'Grocery', 'Salon & Spa'
  final double gstRate; // e.g. 18.0 for 18%
  final bool isService;
  final String? subCategory; // e.g. 'Hair Styling', 'Facial & Skin', 'Grains & Staples'
  final int? durationMinutes; // e.g. 30, 45, 60 mins for services
  final String? specialist; // e.g. 'Senior Stylist', 'Skin Therapist'
  final double? mrp; // e.g. 220.0 (where selling price is 180.0)
  final String? description;
  final String? itemCode; // e.g. 'GRO-101', 'SAL-101'
  final String? iconEmoji; // e.g. '🌾', '🥛', '✂️', '🧖‍♀️'
  final String? imagePath; // Local photo / image file path or URI
  final String? hsnSac; // HSN/SAC tax classification code
  final int lowStockThreshold;
  final int? lowStockThresholdMilli;
  final int? maxStockLevel;
  final String? shelfLocation;
  final DateTime? nearestExpiryDate;
  final int activeBatchCount;
  final bool hasExpiredBatch;
  final DateTime? archivedAt;
  final String? barcode;
  final String? barcodeType; // 'code128' | 'ean13' | 'ean8' | 'upca' | 'qr'

  const ProductItem({
    required this.id,
    required this.name,
    required this.price,
    this.costPrice,
    required this.unit,
    required this.stockQuantity,
    this.stockMilli,
    required this.category,
    this.gstRate = 18.0,
    this.isService = false,
    this.subCategory,
    this.durationMinutes,
    this.specialist,
    this.mrp,
    this.description,
    this.itemCode,
    this.iconEmoji,
    this.imagePath,
    this.hsnSac,
    this.lowStockThreshold = 5,
    this.lowStockThresholdMilli,
    this.maxStockLevel,
    this.shelfLocation,
    this.nearestExpiryDate,
    this.activeBatchCount = 0,
    this.hasExpiredBatch = false,
    this.archivedAt,
    this.barcode,
    this.barcodeType,
  });

  int get effectiveStockMilli =>
      stockMilli ?? (stockQuantity * QuantityFormatter.scale);

  double get effectiveStockQuantity =>
      QuantityFormatter.fromMilli(effectiveStockMilli);

  String get formattedStockQuantity =>
      QuantityFormatter.formatMilli(effectiveStockMilli);

  int get effectiveLowStockThresholdMilli =>
      lowStockThresholdMilli ?? (lowStockThreshold * QuantityFormatter.scale);

  double get effectiveLowStockThreshold =>
      QuantityFormatter.fromMilli(effectiveLowStockThresholdMilli);

  bool get isOutOfStock => !isService && effectiveStockMilli <= 0;

  bool get isLowStockWarning =>
      !isService &&
      effectiveStockMilli > 0 &&
      effectiveStockMilli <= effectiveLowStockThresholdMilli;

  bool get needsRestock =>
      !isService && effectiveStockMilli <= effectiveLowStockThresholdMilli;

  double? get grossMarginAmount =>
      (costPrice != null && price >= 0) ? (price - costPrice!) : null;

  double? get grossMarginPercent =>
      (costPrice != null && price > 0)
          ? (((price - costPrice!) / price) * 100.0)
          : null;

  double get suggestedReorderQuantity {
    if (isService || maxStockLevel == null || maxStockLevel! <= 0) {
      return 0.0;
    }
    final diff = maxStockLevel! - effectiveStockQuantity;
    return diff > 0 ? diff : 0.0;
  }

  bool isExpiredNearestAt([DateTime? reference]) {
    if (hasExpiredBatch) return true;
    if (nearestExpiryDate == null) return false;
    final ref = reference ?? DateTime.now();
    final expDay = DateTime(
      nearestExpiryDate!.year,
      nearestExpiryDate!.month,
      nearestExpiryDate!.day,
    );
    final refDay = DateTime(ref.year, ref.month, ref.day);
    return expDay.isBefore(refDay);
  }

  bool isExpiringWithinDays(int alertDays, [DateTime? reference]) {
    if (isService || nearestExpiryDate == null) return false;
    final ref = reference ?? DateTime.now();
    final expDay = DateTime(
      nearestExpiryDate!.year,
      nearestExpiryDate!.month,
      nearestExpiryDate!.day,
    );
    final refDay = DateTime(ref.year, ref.month, ref.day);
    final days = expDay.difference(refDay).inDays;
    return days >= 0 && days <= alertDays;
  }

  ProductItem copyWith({
    String? id,
    String? name,
    double? price,
    double? costPrice,
    bool clearCostPrice = false,
    String? unit,
    int? stockQuantity,
    int? stockMilli,
    bool clearStockMilli = false,
    String? category,
    double? gstRate,
    bool? isService,
    String? subCategory,
    int? durationMinutes,
    String? specialist,
    double? mrp,
    String? description,
    String? itemCode,
    String? iconEmoji,
    String? imagePath,
    String? hsnSac,
    int? lowStockThreshold,
    int? lowStockThresholdMilli,
    bool clearLowStockThresholdMilli = false,
    int? maxStockLevel,
    bool clearMaxStockLevel = false,
    String? shelfLocation,
    bool clearShelfLocation = false,
    DateTime? nearestExpiryDate,
    bool clearNearestExpiryDate = false,
    int? activeBatchCount,
    bool? hasExpiredBatch,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    String? barcode,
    bool clearBarcode = false,
    String? barcodeType,
  }) {
    return ProductItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      costPrice: clearCostPrice ? null : (costPrice ?? this.costPrice),
      unit: unit ?? this.unit,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      stockMilli: clearStockMilli ? null : (stockMilli ?? this.stockMilli),
      category: category ?? this.category,
      gstRate: gstRate ?? this.gstRate,
      isService: isService ?? this.isService,
      subCategory: subCategory ?? this.subCategory,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      specialist: specialist ?? this.specialist,
      mrp: mrp ?? this.mrp,
      description: description ?? this.description,
      itemCode: itemCode ?? this.itemCode,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      imagePath: imagePath ?? this.imagePath,
      hsnSac: hsnSac ?? this.hsnSac,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      lowStockThresholdMilli: clearLowStockThresholdMilli
          ? null
          : (lowStockThresholdMilli ?? this.lowStockThresholdMilli),
      maxStockLevel:
          clearMaxStockLevel ? null : (maxStockLevel ?? this.maxStockLevel),
      shelfLocation:
          clearShelfLocation ? null : (shelfLocation ?? this.shelfLocation),
      nearestExpiryDate: clearNearestExpiryDate
          ? null
          : (nearestExpiryDate ?? this.nearestExpiryDate),
      activeBatchCount: activeBatchCount ?? this.activeBatchCount,
      hasExpiredBatch: hasExpiredBatch ?? this.hasExpiredBatch,
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
      barcodeType: clearBarcode ? null : (barcodeType ?? this.barcodeType),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        price,
        costPrice,
        unit,
        stockQuantity,
        stockMilli,
        category,
        gstRate,
        isService,
        subCategory,
        durationMinutes,
        specialist,
        mrp,
        description,
        itemCode,
        iconEmoji,
        imagePath,
        hsnSac,
        lowStockThreshold,
        lowStockThresholdMilli,
        maxStockLevel,
        shelfLocation,
        nearestExpiryDate,
        activeBatchCount,
        hasExpiredBatch,
        archivedAt,
        barcode,
        barcodeType,
      ];
}
