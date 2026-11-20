/// Request model for saving merchant location and tax registration details (Step 4 of Onboarding).
/// Endpoint: PUT /api/v1/account/location-tax
class UpdateLocationTaxRequestModel {
  final String country;
  final String state;
  final String city;
  final String taxRegistration;
  final String taxId;
  final String? address;
  final String? pinCode;

  const UpdateLocationTaxRequestModel({
    this.country = 'India',
    required this.state,
    required this.city,
    this.taxRegistration = 'unregistered',
    this.taxId = '',
    this.address,
    this.pinCode,
  });

  Map<String, dynamic> toJson() => {
    'country': country.trim(),
    'state': state.trim(),
    'city': city.trim(),
    'taxRegistration': taxRegistration.trim(),
    'taxId': taxId.trim(),
    if (address != null && address!.trim().isNotEmpty)
      'address': address!.trim(),
    if (pinCode != null && pinCode!.trim().isNotEmpty)
      'pinCode': pinCode!.trim(),
  };

  factory UpdateLocationTaxRequestModel.fromJson(Map<String, dynamic> json) =>
      UpdateLocationTaxRequestModel(
        country: (json['country'] as String?) ?? 'India',
        state: (json['state'] as String?) ?? '',
        city: (json['city'] as String?) ?? '',
        taxRegistration: (json['taxRegistration'] as String?) ?? 'Registered',
        taxId: (json['taxId'] ?? json['gstin']) as String? ?? '',
        address: json['address'] as String?,
        pinCode: json['pinCode'] as String?,
      );
}
