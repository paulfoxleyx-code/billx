import 'package:equatable/equatable.dart';

enum PartyStatus {
  settled,
  owesYou,
  overdue;

  String get displayName {
    switch (this) {
      case PartyStatus.settled:
        return 'Settled';
      case PartyStatus.owesYou:
        return 'Owes you';
      case PartyStatus.overdue:
        return 'Overdue';
    }
  }
}

/// Domain entity representing a customer or party in SM-BillX.
class PartyItem extends Equatable {
  final String id;
  final String name;
  final String? businessName;
  final String phoneNumber;
  final String initials;
  final double balance;
  final PartyStatus status;
  final String? businessAddress;
  final String? gstin;
  final String? email;
  final String? pinCode;
  final String? paymentTerms;

  const PartyItem({
    required this.id,
    required this.name,
    this.businessName,
    required this.phoneNumber,
    required this.initials,
    required this.balance,
    required this.status,
    this.businessAddress,
    this.gstin,
    this.email,
    this.pinCode,
    this.paymentTerms,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        businessName,
        phoneNumber,
        initials,
        balance,
        status,
        businessAddress,
        gstin,
        email,
        pinCode,
        paymentTerms,
      ];
}

