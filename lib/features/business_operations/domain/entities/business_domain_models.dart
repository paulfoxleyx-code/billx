import 'package:equatable/equatable.dart';

/// Vertical-specific item attributes attached to a [ProductItem] by ID.
class VerticalProductSpecs extends Equatable {
  final String productId;
  final String verticalKey;
  final Map<String, String> attributes;
  final DateTime updatedAt;

  const VerticalProductSpecs({
    required this.productId,
    required this.verticalKey,
    this.attributes = const {},
    required this.updatedAt,
  });

  bool get hasAnyAttribute =>
      attributes.values.any((v) => v.trim().isNotEmpty);

  String valueFor(String key) => attributes[key]?.trim() ?? '';

  /// Returns non-empty values in field order for compact badges / subtitles.
  List<String> nonEmptyValues(Iterable<String> keys) {
    final list = <String>[];
    for (final k in keys) {
      final v = valueFor(k);
      if (v.isNotEmpty) list.add(v);
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'verticalKey': verticalKey,
        'attributes': attributes,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory VerticalProductSpecs.fromJson(Map<String, dynamic> json) {
    final rawAttrs = json['attributes'] as Map<String, dynamic>? ?? const {};
    return VerticalProductSpecs(
      productId: json['productId'] as String,
      verticalKey: (json['verticalKey'] as String?) ?? 'custom',
      attributes: rawAttrs.map((k, v) => MapEntry(k, v?.toString() ?? '')),
      updatedAt: DateTime.tryParse(
            json['updatedAt']?.toString() ?? '',
          )?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }

  @override
  List<Object?> get props => [productId, verticalKey, attributes, updatedAt];
}

/// Real staff / advisor / technician / doctor / contractor / driver record
/// assigned to bills and tracked in the vertical hub (no dummy pre-seeding).
class VerticalTeamMember extends Equatable {
  final String id;
  final String verticalKey;
  final String name;
  final String roleLabel;
  final double commissionPercent;
  final String phone;
  final bool isActive;

  const VerticalTeamMember({
    required this.id,
    required this.verticalKey,
    required this.name,
    this.roleLabel = '',
    this.commissionPercent = 0.0,
    this.phone = '',
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'verticalKey': verticalKey,
        'name': name,
        'roleLabel': roleLabel,
        'commissionPercent': commissionPercent,
        'phone': phone,
        'isActive': isActive,
      };

  factory VerticalTeamMember.fromJson(Map<String, dynamic> json) {
    return VerticalTeamMember(
      id: json['id'] as String,
      verticalKey: (json['verticalKey'] as String?) ?? 'custom',
      name: (json['name'] as String?) ?? '',
      roleLabel: (json['roleLabel'] as String?) ?? '',
      commissionPercent:
          (json['commissionPercent'] as num?)?.toDouble() ?? 0.0,
      phone: (json['phone'] as String?) ?? '',
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  @override
  List<Object?> get props =>
      [id, verticalKey, name, roleLabel, commissionPercent, phone, isActive];
}

/// Vertical-specific context captured on a completed bill (IMEI/Serial, KOT token,
/// Doctor/Patient Rx, Job Card, LR/Route, Engagement Ref) & team attribution.
class VerticalBillTag extends Equatable {
  final String id;
  final String verticalKey;
  final String invoiceNumber;
  final String? partyId;
  final String? customerName;
  final String teamMemberName;
  final double commissionPercent;
  final double totalAmount;
  final Map<String, String> contextFields;
  final List<String> itemNames;
  final DateTime createdAt;

  const VerticalBillTag({
    required this.id,
    required this.verticalKey,
    required this.invoiceNumber,
    this.partyId,
    this.customerName,
    this.teamMemberName = '',
    this.commissionPercent = 0.0,
    required this.totalAmount,
    this.contextFields = const {},
    this.itemNames = const [],
    required this.createdAt,
  });

  double get commissionEarned => totalAmount * (commissionPercent / 100.0);

  Map<String, dynamic> toJson() => {
        'id': id,
        'verticalKey': verticalKey,
        'invoiceNumber': invoiceNumber,
        'partyId': partyId,
        'customerName': customerName,
        'teamMemberName': teamMemberName,
        'commissionPercent': commissionPercent,
        'totalAmount': totalAmount,
        'contextFields': contextFields,
        'itemNames': itemNames,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory VerticalBillTag.fromJson(Map<String, dynamic> json) {
    final rawFields =
        json['contextFields'] as Map<String, dynamic>? ?? const {};
    return VerticalBillTag(
      id: (json['id'] as String?) ?? (json['invoiceNumber'] as String? ?? ''),
      verticalKey: (json['verticalKey'] as String?) ?? 'custom',
      invoiceNumber: (json['invoiceNumber'] as String?) ?? '',
      partyId: json['partyId'] as String?,
      customerName: json['customerName'] as String?,
      teamMemberName: (json['teamMemberName'] as String?) ?? '',
      commissionPercent:
          (json['commissionPercent'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      contextFields: rawFields.map((k, v) => MapEntry(k, v?.toString() ?? '')),
      itemNames: (json['itemNames'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      createdAt: DateTime.tryParse(
            json['createdAt']?.toString() ?? '',
          )?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        verticalKey,
        invoiceNumber,
        partyId,
        customerName,
        teamMemberName,
        commissionPercent,
        totalAmount,
        contextFields,
        itemNames,
        createdAt,
      ];
}

/// Customer / party industry profile persisted locally in SQLite.
class VerticalPartyProfile extends Equatable {
  final String partyId;
  final String verticalKey;
  final Map<String, String> attributes;
  final DateTime updatedAt;

  const VerticalPartyProfile({
    required this.partyId,
    required this.verticalKey,
    this.attributes = const {},
    required this.updatedAt,
  });

  bool get hasAnyAttribute =>
      attributes.values.any((v) => v.trim().isNotEmpty);

  Map<String, dynamic> toJson() => {
        'partyId': partyId,
        'verticalKey': verticalKey,
        'attributes': attributes,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory VerticalPartyProfile.fromJson(Map<String, dynamic> json) {
    final rawAttrs = json['attributes'] as Map<String, dynamic>? ?? const {};
    return VerticalPartyProfile(
      partyId: json['partyId'] as String,
      verticalKey: (json['verticalKey'] as String?) ?? 'custom',
      attributes: rawAttrs.map((k, v) => MapEntry(k, v?.toString() ?? '')),
      updatedAt: DateTime.tryParse(
            json['updatedAt']?.toString() ?? '',
          )?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }

  @override
  List<Object?> get props => [partyId, verticalKey, attributes, updatedAt];
}
