import '../../domain/entities/party_item.dart';

class PartyItemModel extends PartyItem {
  const PartyItemModel({
    required super.id,
    required super.name,
    super.businessName,
    required super.phoneNumber,
    required super.initials,
    required super.balance,
    required super.status,
    super.businessAddress,
    super.gstin,
    super.email,
    super.pinCode,
    super.paymentTerms,
  });

  factory PartyItemModel.fromJson(Map<String, dynamic> json) {
    return PartyItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      businessName: json['businessName'] as String?,
      phoneNumber: json['phoneNumber'] as String,
      initials: json['initials'] as String,
      balance: (json['balance'] as num).toDouble(),
      status: PartyStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => PartyStatus.settled,
      ),
      businessAddress: json['businessAddress'] as String?,
      gstin: json['gstin'] as String?,
      email: json['email'] as String?,
      pinCode: json['pinCode'] as String?,
      paymentTerms: json['paymentTerms'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (businessName != null) 'businessName': businessName,
      'phoneNumber': phoneNumber,
      'initials': initials,
      'balance': balance,
      'status': status.name,
      if (businessAddress != null) 'businessAddress': businessAddress,
      if (gstin != null) 'gstin': gstin,
      if (email != null) 'email': email,
      if (pinCode != null) 'pinCode': pinCode,
      if (paymentTerms != null) 'paymentTerms': paymentTerms,
    };
  }

  factory PartyItemModel.fromEntity(PartyItem entity) {
    return PartyItemModel(
      id: entity.id,
      name: entity.name,
      businessName: entity.businessName,
      phoneNumber: entity.phoneNumber,
      initials: entity.initials,
      balance: entity.balance,
      status: entity.status,
      businessAddress: entity.businessAddress,
      gstin: entity.gstin,
      email: entity.email,
      pinCode: entity.pinCode,
      paymentTerms: entity.paymentTerms,
    );
  }
}
