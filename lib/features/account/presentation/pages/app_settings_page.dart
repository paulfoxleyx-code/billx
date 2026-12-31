import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import 'backup_and_export_page.dart';
import 'barcode_settings_page.dart';
import 'help_support_page.dart';
import 'inventory_settings_page.dart';
import 'invoice_settings_page.dart';
import 'language_region_page.dart';
import 'notifications_page.dart';
import 'security_page.dart';
import 'thermal_printer_settings_page.dart';
import '../../../ai_assistant/presentation/pages/ai_vision_prompt_page.dart';
import '../../../business_operations/presentation/pages/business_operations_settings_page.dart';

import '../../../../core/widgets/common_app_bar.dart';

class AppSettingsPage extends StatelessWidget {
  const AppSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'App Settings',
        subtitle: 'Make SM BillX work your way',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(context),
          tablet: (context) => _buildConstrained(context, isDesktop: false),
          desktop: (context) => _buildConstrained(context, isDesktop: true),
        ),
      ),
    );
  }

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _buildContent(context),
        ],
      ),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    return TabletConstrainedBody.form(
      isDesktop: isDesktop,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _buildContent(context),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    OnboardingPreferences prefs = const OnboardingPreferences();
    try {
      final state = context.watch<AccountBloc>().state;
      if (state is AccountLoadedState) {
        prefs = state.preferences;
      }
    } catch (_) {}

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Billing preferences', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _settingRow(
          context,
          'Billing & print modes',
          prefs.billingType == BillingType.both
              ? 'Both Standard Invoice & Thermal Printing active'
              : prefs.billingType == BillingType.thermal
                  ? 'Thermal Printing active · Tap to add invoice'
                  : 'Standard Invoice active · Tap to add thermal',
          onTap: () => _showBillingModesSheet(context, prefs),
        ),
        if (prefs.billingType.isInvoiceEnabled)
          _settingRow(
            context,
            'Invoice settings',
            'Numbering, taxes and payment terms',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) {
                    try {
                      return BlocProvider.value(
                        value: context.read<AccountBloc>(),
                        child: const InvoiceSettingsPage(),
                      );
                    } catch (_) {
                      return const InvoiceSettingsPage();
                    }
                  },
                ),
              );
            },
          )
        else
          _settingRow(
            context,
            '+ Add standard invoice',
            'Enable A4 / PDF tax invoices & layouts for your shop',
            onTap: () => _showEnableFeatureDialog(context, prefs, enableThermal: false),
          ),
        if (prefs.billingType.isThermalEnabled)
          _settingRow(
            context,
            'Thermal printer settings',
            'Bluetooth pairing, 58mm / 80mm ESC/POS counter receipts',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) {
                    try {
                      return BlocProvider.value(
                        value: context.read<AccountBloc>(),
                        child: const ThermalPrinterSettingsPage(),
                      );
                    } catch (_) {
                      return const ThermalPrinterSettingsPage();
                    }
                  },
                ),
              );
            },
          )
        else
          _settingRow(
            context,
            '+ Add thermal printer',
            'Enable 58mm / 80mm ESC/POS counter receipts for your shop',
            onTap: () => _showEnableFeatureDialog(context, prefs, enableThermal: true),
          ),
        if (prefs.businessType != BusinessType.services)
          _settingRow(
            context,
            'Barcode & Labels',
            prefs.barcodeSettings.enabled
                ? 'Active · ${prefs.barcodeSettings.defaultType.displayName} · ${prefs.barcodeSettings.labelSize.displayName}'
                : 'Off · Tap to enable product barcodes & sticker labels',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) {
                    try {
                      return BlocProvider.value(
                        value: context.read<AccountBloc>(),
                        child: const BarcodeSettingsPage(),
                      );
                    } catch (_) {
                      return const BarcodeSettingsPage();
                    }
                  },
                ),
              );
            },
          ),
        _settingRow(
          context,
          'Business Type & Operations',
          '${prefs.businessType.displayName} · ${prefs.businessCategory}',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) {
                  try {
                    return BlocProvider.value(
                      value: context.read<AccountBloc>(),
                      child: const BusinessOperationsSettingsPage(),
                    );
                  } catch (_) {
                    return const BusinessOperationsSettingsPage();
                  }
                },
              ),
            );
          },
        ),
        _settingRow(
          context,
          'Inventory & Stock Options',
          prefs.effectiveInventoryCapabilities.summaryLine,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) {
                  try {
                    return BlocProvider.value(
                      value: context.read<AccountBloc>(),
                      child: const InventorySettingsPage(),
                    );
                  } catch (_) {
                    return const InventorySettingsPage();
                  }
                },
              ),
            );
          },
        ),
        _settingRow(
          context,
          'Notifications',
          'Due reminders and payment updates',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsPage()),
          ),
        ),
        _settingRow(
          context,
          'Language & region',
          'English · India · INR',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LanguageRegionPage()),
          ),
        ),
        if (FeatureFlags.enableAiAssistant) ...[
          const SizedBox(height: 20),
          Text(
            'AI & Automation',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 18),
          _switchSettingRow(
            context,
            'AI Vision & Prompt Assistant',
            prefs.enableAiVisionAssistant
                ? 'Active · Shortcut shown on Dashboard'
                : 'Disabled · Hidden from Dashboard',
            value: prefs.enableAiVisionAssistant,
            onChanged: (val) {
              context.read<AccountBloc>().add(
                    SavePreferencesEvent(
                      prefs.copyWith(enableAiVisionAssistant: val),
                    ),
                  );
            },
          ),
          _settingRow(
            context,
            'Open AI Vision & Prompt Assistant',
            'Upload photos and generate multimodal content',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AiVisionPromptPage()),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Text('Account & data', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _settingRow(
          context,
          'Security',
          'App lock and signed-in devices',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SecurityPage()),
          ),
        ),
        _settingRow(
          context,
          'Backup & export',
          FeatureFlags.enableSync
              ? 'Sync status and data downloads'
              : 'Local backups and data downloads',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BackupAndExportPage()),
          ),
        ),
        _settingRow(
          context,
          'Help & support',
          'Guides, support and app details',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const HelpSupportPage()),
          ),
        ),
      ],
    );
  }

  Widget _settingRow(
    BuildContext context,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap ?? () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$title settings coming soon'), behavior: SnackBarBehavior.floating),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textPrimary),
          ],
        ),
      ),
    );
  }

  Widget _switchSettingRow(
    BuildContext context,
    String title,
    String subtitle, {
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }

  void _showEnableFeatureDialog(
    BuildContext context,
    OnboardingPreferences prefs, {
    required bool enableThermal,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: enableThermal ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      enableThermal ? Icons.print_outlined : Icons.description_outlined,
                      color: enableThermal ? const Color(0xFFD97706) : const Color(0xFF0F3E99),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          enableThermal ? 'Enable Thermal POS Printing?' : 'Enable Standard Invoices?',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          enableThermal ? '58mm / 80mm ESC/POS Counter Receipts' : 'A4 / PDF Tax Invoices & Templates',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  enableThermal
                      ? (FeatureFlags.enableUsbPrinting
                          ? 'This will enable thermal receipt generation and Bluetooth/USB POS printing across your checkout and billing flows, while preserving your standard invoices.'
                          : 'This will enable thermal receipt generation and Bluetooth POS printing across your checkout and billing flows, while preserving your standard invoices.')
                      : 'This will enable professional A4 & PDF tax invoices with customizable layouts (Classic, Compact, Modern) and WhatsApp sharing across your billing flows.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(bottomSheetContext).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(bottomSheetContext).pop();
                        final updatedPrefs = prefs.copyWith(
                          billingType: BillingType.both,
                        );
                        try {
                          context.read<AccountBloc>().add(SavePreferencesEvent(updatedPrefs));
                        } catch (_) {}

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(enableThermal
                                ? 'Thermal printer enabled! Both Invoice & Thermal are now active.'
                                : 'Standard invoices enabled! Both Invoice & Thermal are now active.'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: const Color(0xFF0F3E99),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F3E99),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: Text(
                        enableThermal ? 'Enable Thermal' : 'Enable Invoice',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  void _showBillingModesSheet(BuildContext context, OnboardingPreferences prefs) {
    bool hasInvoice = prefs.billingType.isInvoiceEnabled;
    bool hasThermal = prefs.billingType.isThermalEnabled;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Material(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Billing & Print Modes',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Select which billing outputs are enabled for your store',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 20),

                    // Option 1: Standard Invoice
                    Material(
                      color: Colors.transparent,
                      child: SwitchListTile(
                        value: hasInvoice,
                        title: const Text('Standard Invoice (A4 / PDF)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                        subtitle: const Text('Full tax invoice, GST table & WhatsApp sharing', style: TextStyle(fontSize: 12.5)),
                        activeTrackColor: const Color(0xFF0F3E99),
                        onChanged: (val) {
                          if (!val && !hasThermal) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('At least one billing mode must remain enabled')),
                            );
                            return;
                          }
                          setSheetState(() => hasInvoice = val);
                        },
                      ),
                    ),
                    const Divider(),

                    // Option 2: Thermal Printing
                    Material(
                      color: Colors.transparent,
                      child: SwitchListTile(
                        value: hasThermal,
                        title: const Text('Thermal POS Printing (58mm / 80mm)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                        subtitle: const Text('Fast compact counter receipts for ESC/POS printers', style: TextStyle(fontSize: 12.5)),
                        activeTrackColor: const Color(0xFF0F3E99),
                        onChanged: (val) {
                          if (!val && !hasInvoice) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('At least one billing mode must remain enabled')),
                            );
                            return;
                          }
                          setSheetState(() => hasThermal = val);
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(bottomSheetContext).pop();
                          BillingType newType;
                          if (hasInvoice && hasThermal) {
                            newType = BillingType.both;
                          } else if (hasInvoice) {
                            newType = BillingType.invoice;
                          } else {
                            newType = BillingType.thermal;
                          }

                          final updated = prefs.copyWith(billingType: newType);
                          try {
                            context.read<AccountBloc>().add(SavePreferencesEvent(updated));
                          } catch (_) {}

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Billing modes updated: ${newType.displayName}'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: const Color(0xFF0F3E99),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F3E99),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
