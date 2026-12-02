import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

/// Account Settings page for configuring product barcode generation & label stickers.
class BarcodeSettingsPage extends StatefulWidget {
  const BarcodeSettingsPage({super.key});

  @override
  State<BarcodeSettingsPage> createState() => _BarcodeSettingsPageState();
}

class _BarcodeSettingsPageState extends State<BarcodeSettingsPage> {
  late OnboardingPreferences _basePreferences;
  late BarcodeSettings _settings;
  String _businessName = 'Your Store';
  bool _initialized = false;

  late final TextEditingController _prefixController;
  late final TextEditingController _widthController;
  late final TextEditingController _heightController;

  @override
  void initState() {
    super.initState();
    _basePreferences = const OnboardingPreferences();
    _settings = const BarcodeSettings();
    _prefixController = TextEditingController(text: _settings.code128Prefix);
    _widthController = TextEditingController(
      text: _settings.customWidthMm.toStringAsFixed(0),
    );
    _heightController = TextEditingController(
      text: _settings.customHeightMm.toStringAsFixed(0),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState) {
        _basePreferences = state.preferences;
        _settings = state.preferences.barcodeSettings;
        if (state.profile.storeName.trim().isNotEmpty) {
          _businessName = state.profile.storeName.trim();
        }
        _syncControllers();
      }
    } catch (_) {}
  }

  void _syncControllers() {
    _prefixController.text = _settings.code128Prefix;
    _widthController.text = _settings.customWidthMm.toStringAsFixed(0);
    _heightController.text = _settings.customHeightMm.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _prefixController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _resetToDefaults() {
    setState(() {
      _settings = const BarcodeSettings();
      _syncControllers();
    });
  }

  void _saveSettings() {
    final sanitizedPrefix = BarcodeSettings.sanitizePrefix(_prefixController.text);
    final customW =
        double.tryParse(_widthController.text.trim()) ?? _settings.customWidthMm;
    final customH =
        double.tryParse(_heightController.text.trim()) ?? _settings.customHeightMm;

    final finalSettings = _settings.copyWith(
      code128Prefix: sanitizedPrefix,
      customWidthMm: customW.clamp(20.0, 210.0).toDouble(),
      customHeightMm: customH.clamp(15.0, 297.0).toDouble(),
    );

    try {
      context.read<AccountBloc>().add(
            SavePreferencesEvent(
              _basePreferences.copyWith(barcodeSettings: finalSettings),
            ),
          );
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Barcode & label settings saved'),
          backgroundColor: AppColors.primaryBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).maybePop();
    }
  }

  String _previewValue() {
    switch (_settings.defaultType) {
      case BarcodeType.ean13:
        return '2000000000015';
      case BarcodeType.qr:
        return '${_settings.code128Prefix}000001';
      case BarcodeType.code128:
      case BarcodeType.ean8:
      case BarcodeType.upca:
        return '${_settings.code128Prefix}000001';
    }
  }

  bw.Barcode _previewSymbology() {
    switch (_settings.defaultType) {
      case BarcodeType.ean13:
        return bw.Barcode.ean13();
      case BarcodeType.qr:
        return bw.Barcode.qrCode();
      case BarcodeType.ean8:
        return bw.Barcode.ean8();
      case BarcodeType.upca:
        return bw.Barcode.upcA();
      case BarcodeType.code128:
        return bw.Barcode.code128();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'Barcode & Labels',
        subtitle: 'Generation, sticker size & printing defaults',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          mobile: (_) => SingleChildScrollView(
            padding: AppDimensions.screenPaddingMobile,
            child: _buildBody(),
          ),
          tablet: (_) => TabletConstrainedBody.form(
            isDesktop: false,
            child: _buildBody(),
          ),
          desktop: (_) => TabletConstrainedBody.form(
            isDesktop: true,
            child: _buildBody(),
          ),
        ),
      ),
      bottomNavigationBar: ResponsiveBottomBar(
        child: SizedBox(
          height: 52,
          child: ElevatedButton(
            key: const Key('barcode_settings_save_btn'),
            onPressed: _saveSettings,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            ),
            child: Text(
              'Save Settings',
              style: AppTextStyles.actionButtonText.copyWith(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final isEnabled = _settings.enabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Material(
          color: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusLarge,
            side: const BorderSide(color: AppColors.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
            key: const Key('barcode_master_switch'),
            title: Text(
              'Enable barcode & labels',
              style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              isEnabled
                  ? 'Product barcodes and label printing are active'
                  : 'Turn on to generate barcodes and print product labels',
              style: AppTextStyles.cardSubtitle,
            ),
            activeThumbColor: AppColors.primaryBlue,
            value: isEnabled,
            onChanged: (value) {
              setState(() {
                _settings = _settings.copyWith(enabled: value);
              });
            },
          ),
        ),
        const SizedBox(height: 18),

        // Options are disabled and visually muted while master switch is OFF
        AbsorbPointer(
          absorbing: !isEnabled,
          child: Opacity(
            opacity: isEnabled ? 1.0 : 0.45,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live label preview',
                  style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 10),
                _buildLivePreviewCard(),
                const SizedBox(height: 22),

                Text(
                  'Generation defaults',
                  style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 10),
                Text('Default barcode format', style: AppTextStyles.cardTitle),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BarcodeSettings.defaultTypeOptions.map((type) {
                    final selected = _settings.defaultType == type;
                    return ChoiceChip(
                      label: Text(type.displayName),
                      selected: selected,
                      onSelected: isEnabled
                          ? (_) => setState(
                                () => _settings = _settings.copyWith(
                                  defaultType: type,
                                ),
                              )
                          : null,
                      selectedColor: const Color(0xFFEFF6FF),
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.primaryBlue
                            : AppColors.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Auto-generate on new product',
                    style: AppTextStyles.cardTitle,
                  ),
                  subtitle: Text(
                    'Automatically generate a barcode when saving a product without one',
                    style: AppTextStyles.cardSubtitle,
                  ),
                  value: _settings.autoGenerateOnNewProduct,
                  activeThumbColor: AppColors.primaryBlue,
                  onChanged: isEnabled
                      ? (v) => setState(
                            () => _settings =
                                _settings.copyWith(autoGenerateOnNewProduct: v),
                          )
                      : null,
                ),
                const SizedBox(height: 10),

                Text(
                  'Code 128 prefix (1–4 chars A–Z0–9)',
                  style: AppTextStyles.cardTitle,
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('barcode_prefix_field'),
                  enabled: isEnabled,
                  controller: _prefixController,
                  maxLength: 4,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                  ],
                  decoration: InputDecoration(
                    hintText: 'BX',
                    counterText: '',
                    helperText:
                        'Sample generated code: ${BarcodeSettings.sanitizePrefix(_prefixController.text)}000001',
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _settings = _settings.copyWith(code128Prefix: val);
                    });
                  },
                ),
                const SizedBox(height: 22),

                Text(
                  'Label size',
                  style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BarcodeLabelSize.values.map((size) {
                    final selected = _settings.labelSize == size;
                    return ChoiceChip(
                      label: Text(size.displayName),
                      selected: selected,
                      onSelected: isEnabled
                          ? (_) => setState(
                                () => _settings = _settings.copyWith(
                                  labelSize: size,
                                ),
                              )
                          : null,
                      selectedColor: const Color(0xFFEFF6FF),
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.primaryBlue
                            : AppColors.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    );
                  }).toList(),
                ),
                if (_settings.labelSize == BarcodeLabelSize.custom) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          enabled: isEnabled,
                          controller: _widthController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Width (mm)',
                            border: OutlineInputBorder(
                              borderRadius: AppDimensions.borderRadiusMedium,
                            ),
                          ),
                          onChanged: (v) {
                            final parsed = double.tryParse(v);
                            if (parsed != null) {
                              setState(() {
                                _settings = _settings.copyWith(
                                  customWidthMm: parsed,
                                );
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          enabled: isEnabled,
                          controller: _heightController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Height (mm)',
                            border: OutlineInputBorder(
                              borderRadius: AppDimensions.borderRadiusMedium,
                            ),
                          ),
                          onChanged: (v) {
                            final parsed = double.tryParse(v);
                            if (parsed != null) {
                              setState(() {
                                _settings = _settings.copyWith(
                                  customHeightMm: parsed,
                                );
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 22),

                Text(
                  'Label content',
                  style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Show product name', style: AppTextStyles.cardTitle),
                  value: _settings.showName,
                  activeThumbColor: AppColors.primaryBlue,
                  onChanged: isEnabled
                      ? (v) => setState(
                            () => _settings = _settings.copyWith(showName: v),
                          )
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Show price', style: AppTextStyles.cardTitle),
                  value: _settings.showPrice,
                  activeThumbColor: AppColors.primaryBlue,
                  onChanged: isEnabled
                      ? (v) => setState(
                            () => _settings = _settings.copyWith(showPrice: v),
                          )
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Show code text', style: AppTextStyles.cardTitle),
                  value: _settings.showCodeText,
                  activeThumbColor: AppColors.primaryBlue,
                  onChanged: isEnabled
                      ? (v) => setState(
                            () => _settings =
                                _settings.copyWith(showCodeText: v),
                          )
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title:
                      Text('Show business name', style: AppTextStyles.cardTitle),
                  value: _settings.showBusinessName,
                  activeThumbColor: AppColors.primaryBlue,
                  onChanged: isEnabled
                      ? (v) => setState(
                            () => _settings =
                                _settings.copyWith(showBusinessName: v),
                          )
                      : null,
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Default label copies',
                        style: AppTextStyles.cardTitle,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: const Key('barcode_copies_dec'),
                          onPressed: isEnabled && _settings.defaultCopies > 1
                              ? () => setState(
                                    () => _settings = _settings.copyWith(
                                      defaultCopies:
                                          _settings.defaultCopies - 1,
                                    ),
                                  )
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        SizedBox(
                          width: 32,
                          child: Text(
                            '${_settings.defaultCopies}',
                            key: const Key('barcode_copies_value'),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.cardTitle.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('barcode_copies_inc'),
                          onPressed: isEnabled && _settings.defaultCopies < 99
                              ? () => setState(
                                    () => _settings = _settings.copyWith(
                                      defaultCopies:
                                          _settings.defaultCopies + 1,
                                    ),
                                  )
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Center(
                  child: OutlinedButton.icon(
                    key: const Key('barcode_reset_defaults_btn'),
                    onPressed: isEnabled ? _resetToDefaults : null,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Reset to defaults'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildLivePreviewCard() {
    final value = _previewValue();
    final symbology = _previewSymbology();
    final isQr = _settings.defaultType == BarcodeType.qr;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_settings.showBusinessName) ...[
            Text(
              _businessName,
              style: AppTextStyles.cardSubtitle.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
          ],
          if (_settings.showName) ...[
            Text(
              'Sample Basmati Rice 5kg',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
          ],
          SizedBox(
            width: isQr ? 88 : 200,
            height: isQr ? 88 : 64,
            child: bw.BarcodeWidget(
              barcode: symbology,
              data: value,
              drawText: !isQr && _settings.showCodeText,
              errorBuilder: (context, error) => Center(
                child: Text(
                  'Invalid barcode preview: $error',
                  style: const TextStyle(color: AppColors.statusOverdueText),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          if (isQr && _settings.showCodeText) ...[
            const SizedBox(height: 4),
            Text(value, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 11)),
          ],
          if (_settings.showPrice) ...[
            const SizedBox(height: 6),
            Text(
              '₹240',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '${_settings.effectiveWidthMm.toStringAsFixed(0)} × '
            '${_settings.effectiveHeightMm.toStringAsFixed(0)} mm · '
            '${_settings.labelSize.displayName}',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
