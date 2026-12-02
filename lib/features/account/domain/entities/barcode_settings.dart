import 'package:equatable/equatable.dart';

/// Preferred barcode symbology configured in settings and assigned to products.
enum BarcodeType {
  code128('Code 128', 'code128'),
  ean13('EAN-13', 'ean13'),
  ean8('EAN-8', 'ean8'),
  upca('UPC-A', 'upca'),
  qr('QR Code', 'qr');

  final String displayName;
  final String storageKey;

  const BarcodeType(this.displayName, this.storageKey);

  static BarcodeType fromStorage(String? raw) {
    final normalized = raw?.toLowerCase().trim() ?? '';
    for (final t in BarcodeType.values) {
      if (t.storageKey == normalized || t.name.toLowerCase() == normalized) {
        return t;
      }
    }
    return BarcodeType.code128;
  }
}

/// Supported label paper/sticker presets for PDF and label printing.
enum BarcodeLabelSize {
  size50x30('50×30 mm', 50.0, 30.0),
  size40x30('40×30 mm', 40.0, 30.0),
  size38x25('38×25 mm', 38.0, 25.0),
  a4Sheet3x8('A4 3×8 sheet', 210.0, 297.0),
  custom('Custom', 50.0, 30.0);

  final String displayName;
  final double widthMm;
  final double heightMm;

  const BarcodeLabelSize(this.displayName, this.widthMm, this.heightMm);

  static BarcodeLabelSize fromStorage(String? raw) {
    final normalized = raw?.trim() ?? '';
    for (final s in BarcodeLabelSize.values) {
      if (s.name == normalized) return s;
    }
    return BarcodeLabelSize.size50x30;
  }
}

/// Value object storing barcode generation & label printing settings inside
/// [OnboardingPreferences]. Defaults cleanly with `enabled == false` for
/// existing installs.
class BarcodeSettings extends Equatable {
  final bool enabled;
  final BarcodeType defaultType;
  final bool autoGenerateOnNewProduct;
  final String code128Prefix;
  final BarcodeLabelSize labelSize;
  final double customWidthMm;
  final double customHeightMm;
  final bool showName;
  final bool showPrice;
  final bool showCodeText;
  final bool showBusinessName;
  final int defaultCopies;

  const BarcodeSettings({
    this.enabled = false,
    BarcodeType defaultType = BarcodeType.code128,
    this.autoGenerateOnNewProduct = true,
    this.code128Prefix = 'BX',
    this.labelSize = BarcodeLabelSize.size50x30,
    this.customWidthMm = 50.0,
    this.customHeightMm = 30.0,
    this.showName = true,
    this.showPrice = true,
    this.showCodeText = true,
    this.showBusinessName = false,
    this.defaultCopies = 1,
  }) : defaultType = (defaultType == BarcodeType.code128 ||
                defaultType == BarcodeType.ean13 ||
                defaultType == BarcodeType.qr)
            ? defaultType
            : BarcodeType.code128;

  /// Only `code128`, `ean13`, and `qr` are selectable defaults for generation.
  static const List<BarcodeType> defaultTypeOptions = [
    BarcodeType.code128,
    BarcodeType.ean13,
    BarcodeType.qr,
  ];

  /// Sanitizes user prefix to 1..4 uppercase `A-Z0-9` characters (fallback `'BX'`).
  static String sanitizePrefix(String input) {
    final clean = input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (clean.isEmpty) return 'BX';
    return clean.length > 4 ? clean.substring(0, 4) : clean;
  }

  /// Validates copy count in `1..99`.
  static int sanitizeCopies(int copies) => copies.clamp(1, 99);

  double get effectiveWidthMm => labelSize == BarcodeLabelSize.custom
      ? customWidthMm.clamp(20.0, 210.0)
      : labelSize.widthMm;

  double get effectiveHeightMm => labelSize == BarcodeLabelSize.custom
      ? customHeightMm.clamp(15.0, 297.0)
      : labelSize.heightMm;

  BarcodeSettings copyWith({
    bool? enabled,
    BarcodeType? defaultType,
    bool? autoGenerateOnNewProduct,
    String? code128Prefix,
    BarcodeLabelSize? labelSize,
    double? customWidthMm,
    double? customHeightMm,
    bool? showName,
    bool? showPrice,
    bool? showCodeText,
    bool? showBusinessName,
    int? defaultCopies,
  }) {
    return BarcodeSettings(
      enabled: enabled ?? this.enabled,
      defaultType: defaultType ?? this.defaultType,
      autoGenerateOnNewProduct:
          autoGenerateOnNewProduct ?? this.autoGenerateOnNewProduct,
      code128Prefix: code128Prefix != null
          ? sanitizePrefix(code128Prefix)
          : this.code128Prefix,
      labelSize: labelSize ?? this.labelSize,
      customWidthMm: customWidthMm ?? this.customWidthMm,
      customHeightMm: customHeightMm ?? this.customHeightMm,
      showName: showName ?? this.showName,
      showPrice: showPrice ?? this.showPrice,
      showCodeText: showCodeText ?? this.showCodeText,
      showBusinessName: showBusinessName ?? this.showBusinessName,
      defaultCopies: defaultCopies != null
          ? sanitizeCopies(defaultCopies)
          : this.defaultCopies,
    );
  }

  @override
  List<Object?> get props => [
        enabled,
        defaultType,
        autoGenerateOnNewProduct,
        code128Prefix,
        labelSize,
        customWidthMm,
        customHeightMm,
        showName,
        showPrice,
        showCodeText,
        showBusinessName,
        defaultCopies,
      ];
}
