import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Input control type for an industry-specific metadata field.
enum VerticalFieldType {
  text,
  integer,
  choice,
  multiline,
}

/// Describes one structured metadata field tailored to a business type.
class VerticalFieldDef extends Equatable {
  final String key;
  final String label;
  final String hint;
  final VerticalFieldType type;
  final List<String> options;
  final bool showInTileBadge;

  const VerticalFieldDef({
    required this.key,
    required this.label,
    this.hint = '',
    this.type = VerticalFieldType.text,
    this.options = const [],
    this.showInTileBadge = false,
  });

  @override
  List<Object?> get props => [key, label, hint, type, options, showInTileBadge];
}

/// Persisted operational rules and counters for the active business vertical,
/// saved inside local SQLite (`BusinessSettingsRecords`).
class BusinessOperationsSettings extends Equatable {
  final bool enableItemVerticalSpecs;
  final bool enableTeamAttribution;
  final bool enableBillJobContext;
  final bool blockExpiredBatchSales;
  final bool requireRxForControlledItems;
  final int defaultWarrantyDays;
  final int defaultReturnWindowDays;
  final int nextTokenNumber;

  const BusinessOperationsSettings({
    this.enableItemVerticalSpecs = true,
    this.enableTeamAttribution = false,
    this.enableBillJobContext = false,
    this.blockExpiredBatchSales = false,
    this.requireRxForControlledItems = false,
    this.defaultWarrantyDays = 0,
    this.defaultReturnWindowDays = 0,
    this.nextTokenNumber = 1,
  });

  factory BusinessOperationsSettings.defaultsForSpec(BusinessVerticalSpec spec) {
    return BusinessOperationsSettings(
      enableItemVerticalSpecs: true,
      enableTeamAttribution: spec.defaultEnableTeamAttribution,
      enableBillJobContext: spec.defaultEnableBillJobContext,
      blockExpiredBatchSales: spec.defaultBlockExpiredSales,
      requireRxForControlledItems: spec.key == 'pharmacy',
      defaultWarrantyDays: spec.defaultWarrantyDays,
      defaultReturnWindowDays: spec.defaultReturnWindowDays,
      nextTokenNumber: 1,
    );
  }

  BusinessOperationsSettings copyWith({
    bool? enableItemVerticalSpecs,
    bool? enableTeamAttribution,
    bool? enableBillJobContext,
    bool? blockExpiredBatchSales,
    bool? requireRxForControlledItems,
    int? defaultWarrantyDays,
    int? defaultReturnWindowDays,
    int? nextTokenNumber,
  }) {
    return BusinessOperationsSettings(
      enableItemVerticalSpecs:
          enableItemVerticalSpecs ?? this.enableItemVerticalSpecs,
      enableTeamAttribution:
          enableTeamAttribution ?? this.enableTeamAttribution,
      enableBillJobContext: enableBillJobContext ?? this.enableBillJobContext,
      blockExpiredBatchSales:
          blockExpiredBatchSales ?? this.blockExpiredBatchSales,
      requireRxForControlledItems:
          requireRxForControlledItems ?? this.requireRxForControlledItems,
      defaultWarrantyDays: defaultWarrantyDays ?? this.defaultWarrantyDays,
      defaultReturnWindowDays:
          defaultReturnWindowDays ?? this.defaultReturnWindowDays,
      nextTokenNumber: nextTokenNumber ?? this.nextTokenNumber,
    );
  }

  Map<String, dynamic> toJson() => {
        'enableItemVerticalSpecs': enableItemVerticalSpecs,
        'enableTeamAttribution': enableTeamAttribution,
        'enableBillJobContext': enableBillJobContext,
        'blockExpiredBatchSales': blockExpiredBatchSales,
        'requireRxForControlledItems': requireRxForControlledItems,
        'defaultWarrantyDays': defaultWarrantyDays,
        'defaultReturnWindowDays': defaultReturnWindowDays,
        'nextTokenNumber': nextTokenNumber,
      };

  factory BusinessOperationsSettings.fromJson(
    Map<String, dynamic> json, {
    BusinessOperationsSettings? fallback,
  }) {
    final base = fallback ?? const BusinessOperationsSettings();
    return BusinessOperationsSettings(
      enableItemVerticalSpecs: (json['enableItemVerticalSpecs'] as bool?) ??
          base.enableItemVerticalSpecs,
      enableTeamAttribution: (json['enableTeamAttribution'] as bool?) ??
          base.enableTeamAttribution,
      enableBillJobContext: (json['enableBillJobContext'] as bool?) ??
          base.enableBillJobContext,
      blockExpiredBatchSales: (json['blockExpiredBatchSales'] as bool?) ??
          base.blockExpiredBatchSales,
      requireRxForControlledItems:
          (json['requireRxForControlledItems'] as bool?) ??
              base.requireRxForControlledItems,
      defaultWarrantyDays: (json['defaultWarrantyDays'] as num?)?.toInt() ??
          base.defaultWarrantyDays,
      defaultReturnWindowDays:
          (json['defaultReturnWindowDays'] as num?)?.toInt() ??
              base.defaultReturnWindowDays,
      nextTokenNumber:
          (json['nextTokenNumber'] as num?)?.toInt() ?? base.nextTokenNumber,
    );
  }

  @override
  List<Object?> get props => [
        enableItemVerticalSpecs,
        enableTeamAttribution,
        enableBillJobContext,
        blockExpiredBatchSales,
        requireRxForControlledItems,
        defaultWarrantyDays,
        defaultReturnWindowDays,
        nextTokenNumber,
      ];
}

/// Complete domain profile for a curated or custom business vertical.
class BusinessVerticalSpec extends Equatable {
  final String key;
  final String displayName;
  final String hubTitle;
  final String hubSubtitle;
  final String itemSectionTitle;
  final String billContextTitle;
  final String partyProfileTitle;
  final String registerTitle;
  final String teamRoleTitle;
  final Color accentColor;
  final Color accentSoftBg;
  final Color accentBorder;
  final IconData hubIcon;
  final bool usesSpecializedCosmeticsModule;
  final bool isServiceVertical;
  final bool defaultEnableTeamAttribution;
  final bool defaultEnableBillJobContext;
  final bool defaultBlockExpiredSales;
  final int defaultWarrantyDays;
  final int defaultReturnWindowDays;
  final bool supportsOrderTokenCounter;
  final String? tokenFieldKey;
  final List<VerticalFieldDef> itemFields;
  final List<VerticalFieldDef> billFields;
  final List<VerticalFieldDef> partyFields;
  final List<String> managerHighlights;

  const BusinessVerticalSpec({
    required this.key,
    required this.displayName,
    required this.hubTitle,
    required this.hubSubtitle,
    required this.itemSectionTitle,
    required this.billContextTitle,
    required this.partyProfileTitle,
    required this.registerTitle,
    required this.teamRoleTitle,
    required this.accentColor,
    required this.accentSoftBg,
    required this.accentBorder,
    required this.hubIcon,
    this.usesSpecializedCosmeticsModule = false,
    this.isServiceVertical = false,
    this.defaultEnableTeamAttribution = false,
    this.defaultEnableBillJobContext = false,
    this.defaultBlockExpiredSales = false,
    this.defaultWarrantyDays = 0,
    this.defaultReturnWindowDays = 0,
    this.supportsOrderTokenCounter = false,
    this.tokenFieldKey,
    this.itemFields = const [],
    this.billFields = const [],
    this.partyFields = const [],
    this.managerHighlights = const [],
  });

  @override
  List<Object?> get props => [
        key,
        displayName,
        hubTitle,
        teamRoleTitle,
        usesSpecializedCosmeticsModule,
        isServiceVertical,
        defaultEnableTeamAttribution,
        defaultEnableBillJobContext,
        defaultBlockExpiredSales,
        defaultWarrantyDays,
        defaultReturnWindowDays,
        supportsOrderTokenCounter,
        tokenFieldKey,
        itemFields,
        billFields,
        partyFields,
        managerHighlights,
      ];
}
