import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/barcode_settings.dart';

/// Mapper / serializer for [BarcodeSettings] persisted through
/// [PreferencesLocalDataSourceImpl]. Missing keys cleanly resolve to defaults.
class BarcodeSettingsModel extends BarcodeSettings {
  static const String keyEnabled = 'billx_pref_barcode_enabled';
  static const String keyDefaultType = 'billx_pref_barcode_default_type';
  static const String keyAutoGen = 'billx_pref_barcode_auto_gen';
  static const String keyPrefix = 'billx_pref_barcode_prefix';
  static const String keyLabelSize = 'billx_pref_barcode_label_size';
  static const String keyCustomWidthMm = 'billx_pref_barcode_custom_w_mm';
  static const String keyCustomHeightMm = 'billx_pref_barcode_custom_h_mm';
  static const String keyShowName = 'billx_pref_barcode_show_name';
  static const String keyShowPrice = 'billx_pref_barcode_show_price';
  static const String keyShowCodeText = 'billx_pref_barcode_show_code';
  static const String keyShowBusinessName = 'billx_pref_barcode_show_biz';
  static const String keyDefaultCopies = 'billx_pref_barcode_default_copies';

  const BarcodeSettingsModel({
    super.enabled = false,
    super.defaultType = BarcodeType.code128,
    super.autoGenerateOnNewProduct = true,
    super.code128Prefix = 'BX',
    super.labelSize = BarcodeLabelSize.size50x30,
    super.customWidthMm = 50.0,
    super.customHeightMm = 30.0,
    super.showName = true,
    super.showPrice = true,
    super.showCodeText = true,
    super.showBusinessName = false,
    super.defaultCopies = 1,
  });

  factory BarcodeSettingsModel.fromEntity(BarcodeSettings entity) {
    return BarcodeSettingsModel(
      enabled: entity.enabled,
      defaultType: entity.defaultType,
      autoGenerateOnNewProduct: entity.autoGenerateOnNewProduct,
      code128Prefix: BarcodeSettings.sanitizePrefix(entity.code128Prefix),
      labelSize: entity.labelSize,
      customWidthMm: entity.customWidthMm,
      customHeightMm: entity.customHeightMm,
      showName: entity.showName,
      showPrice: entity.showPrice,
      showCodeText: entity.showCodeText,
      showBusinessName: entity.showBusinessName,
      defaultCopies: BarcodeSettings.sanitizeCopies(entity.defaultCopies),
    );
  }

  factory BarcodeSettingsModel.fromSharedPreferences(SharedPreferences prefs) {
    return BarcodeSettingsModel(
      enabled: prefs.getBool(keyEnabled) ?? false,
      defaultType: BarcodeType.fromStorage(prefs.getString(keyDefaultType)),
      autoGenerateOnNewProduct: prefs.getBool(keyAutoGen) ?? true,
      code128Prefix: BarcodeSettings.sanitizePrefix(
        prefs.getString(keyPrefix) ?? 'BX',
      ),
      labelSize: BarcodeLabelSize.fromStorage(prefs.getString(keyLabelSize)),
      customWidthMm: prefs.getDouble(keyCustomWidthMm) ?? 50.0,
      customHeightMm: prefs.getDouble(keyCustomHeightMm) ?? 30.0,
      showName: prefs.getBool(keyShowName) ?? true,
      showPrice: prefs.getBool(keyShowPrice) ?? true,
      showCodeText: prefs.getBool(keyShowCodeText) ?? true,
      showBusinessName: prefs.getBool(keyShowBusinessName) ?? false,
      defaultCopies: BarcodeSettings.sanitizeCopies(
        prefs.getInt(keyDefaultCopies) ?? 1,
      ),
    );
  }

  Future<void> saveToSharedPreferences(SharedPreferences prefs) async {
    await prefs.setBool(keyEnabled, enabled);
    await prefs.setString(keyDefaultType, defaultType.storageKey);
    await prefs.setBool(keyAutoGen, autoGenerateOnNewProduct);
    await prefs.setString(keyPrefix, code128Prefix);
    await prefs.setString(keyLabelSize, labelSize.name);
    await prefs.setDouble(keyCustomWidthMm, customWidthMm);
    await prefs.setDouble(keyCustomHeightMm, customHeightMm);
    await prefs.setBool(keyShowName, showName);
    await prefs.setBool(keyShowPrice, showPrice);
    await prefs.setBool(keyShowCodeText, showCodeText);
    await prefs.setBool(keyShowBusinessName, showBusinessName);
    await prefs.setInt(keyDefaultCopies, defaultCopies);
  }

  BarcodeSettings toEntity() => BarcodeSettings(
        enabled: enabled,
        defaultType: defaultType,
        autoGenerateOnNewProduct: autoGenerateOnNewProduct,
        code128Prefix: code128Prefix,
        labelSize: labelSize,
        customWidthMm: customWidthMm,
        customHeightMm: customHeightMm,
        showName: showName,
        showPrice: showPrice,
        showCodeText: showCodeText,
        showBusinessName: showBusinessName,
        defaultCopies: defaultCopies,
      );
}
