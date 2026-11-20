/// Request model for saving merchant business details, owner identity,
/// and tax/location information (Step 3 & 4 of Onboarding).
/// Endpoint: PUT /api/v1/account/business-setup
class UpdateBusinessSetupRequestModel {
  final String businessName;
  final String ownerName;
  final String? businessCategory;
  final String? country;
  final String? state;
  final String? city;
  final String? taxRegistration;
  final String? taxId;
  final String? address;

  const UpdateBusinessSetupRequestModel({
    required this.businessName,
    required this.ownerName,
    this.businessCategory,
    this.country,
    this.state,
    this.city,
    this.taxRegistration,
    this.taxId,
    this.address,
  });

  Map<String, dynamic> toJson() => {
    'businessName': businessName.trim(),
    'ownerName': ownerName.trim(),
    if (businessCategory != null && businessCategory!.trim().isNotEmpty)
      'businessCategory': businessCategory!.trim(),
    if (country != null && country!.trim().isNotEmpty) 'country': country!.trim(),
    if (state != null && state!.trim().isNotEmpty) 'state': state!.trim(),
    if (city != null && city!.trim().isNotEmpty) 'city': city!.trim(),
    if (taxRegistration != null && taxRegistration!.trim().isNotEmpty)
      'taxRegistration': taxRegistration!.trim(),
    if (taxId != null && taxId!.trim().isNotEmpty) 'taxId': taxId!.trim(),
    if (address != null && address!.trim().isNotEmpty) 'address': address!.trim(),
  };

  factory UpdateBusinessSetupRequestModel.fromJson(Map<String, dynamic> json) =>
      UpdateBusinessSetupRequestModel(
        businessName: (json['businessName'] ?? json['storeName']) as String? ?? '',
        ownerName: (json['ownerName'] ?? json['name']) as String? ?? '',
        businessCategory: json['businessCategory'] as String?,
        country: json['country'] as String?,
        state: json['state'] as String?,
        city: json['city'] as String?,
        taxRegistration: json['taxRegistration'] as String?,
        taxId: (json['taxId'] ?? json['gstin']) as String?,
        address: json['address'] as String?,
      );
}
