import 'package:equatable/equatable.dart';

/// Represents a product or service catalogue item with price, unit, and inventory/duration.
class ProductItem extends Equatable {
  final String id;
  final String name;
  final double price;
  final String unit; // e.g. 'pack', 'box', 'piece', 'roll', 'session', 'service'
  final int stockQuantity;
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

  const ProductItem({
    required this.id,
    required this.name,
    required this.price,
    required this.unit,
    required this.stockQuantity,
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
  });

  ProductItem copyWith({
    String? id,
    String? name,
    double? price,
    String? unit,
    int? stockQuantity,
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
  }) {
    return ProductItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      stockQuantity: stockQuantity ?? this.stockQuantity,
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
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        price,
        unit,
        stockQuantity,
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
      ];
}
