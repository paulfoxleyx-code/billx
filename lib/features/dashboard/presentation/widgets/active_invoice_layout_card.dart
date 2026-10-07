import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/select_invoice_layout_page.dart';
import '../../../account/presentation/pages/thermal_printer_settings_page.dart';

/// Onboarding-style setup card on the Home Screen displaying the merchant's
/// configured billing and print output format(s) based on what was selected
/// during onboarding (Invoice, Thermal, or Both).
class ActiveInvoiceLayoutCard extends StatelessWidget {
  final VoidCallback? onChangeLayout;

  const ActiveInvoiceLayoutCard({super.key, this.onChangeLayout});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountBloc, AccountState>(
      builder: (context, state) {
        OnboardingPreferences prefs = const OnboardingPreferences();

        if (state is AccountLoadedState) {
          prefs = state.preferences;
        }

        final isInvoiceEnabled = prefs.billingType.isInvoiceEnabled;
        final isThermalEnabled = prefs.billingType.isThermalEnabled;
        final isBoth = isInvoiceEnabled && isThermalEnabled;
        final layoutName = prefs.invoiceLayout;
        final paperSize = prefs.paperSize;
        final thermalLayout = prefs.thermalLayout;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: const Color(0xFFDBEAFE),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header: Configured Format Setup & Change Action
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: Color(0xFF0F3E99),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Configured Format Setup',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F3E99),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: onChangeLayout ?? () => _handleChangeTap(context, prefs),
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 13,
                            color: Color(0xFF0F3E99),
                          ),
                          SizedBox(width: 3),
                          Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F3E99),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Feature Badges based on active billing modes
              if (isBoth)
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 340) {
                      return Column(
                        children: [
                          _buildBadge(
                            context,
                            icon: Icons.description_outlined,
                            iconBg: const Color(0xFFEFF6FF),
                            iconColor: const Color(0xFF0F3E99),
                            title: 'Invoice Layout: $layoutName',
                            subtitle: 'A4 / PDF Format',
                            onTap: () => _openInvoiceLayout(context),
                          ),
                          const SizedBox(height: 8),
                          _buildBadge(
                            context,
                            icon: Icons.print_outlined,
                            iconBg: const Color(0xFFFEF3C7),
                            iconColor: const Color(0xFFD97706),
                            title: 'Thermal Format: $paperSize',
                            subtitle: '$thermalLayout Receipt',
                            onTap: () => _openThermalSettings(context),
                          ),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(
                          child: _buildBadge(
                            context,
                            icon: Icons.description_outlined,
                            iconBg: const Color(0xFFEFF6FF),
                            iconColor: const Color(0xFF0F3E99),
                            title: 'Invoice Layout: $layoutName',
                            subtitle: 'A4 / PDF Format',
                            onTap: () => _openInvoiceLayout(context),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildBadge(
                            context,
                            icon: Icons.print_outlined,
                            iconBg: const Color(0xFFFEF3C7),
                            iconColor: const Color(0xFFD97706),
                            title: 'Thermal Format: $paperSize',
                            subtitle: '$thermalLayout Receipt',
                            onTap: () => _openThermalSettings(context),
                          ),
                        ),
                      ],
                    );
                  },
                )
              else if (isInvoiceEnabled)
                _buildBadge(
                  context,
                  icon: Icons.description_outlined,
                  iconBg: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF0F3E99),
                  title: 'Invoice Layout: $layoutName',
                  subtitle: 'A4 / PDF Tax Invoice · Ready with GST & UPI',
                  onTap: () => _openInvoiceLayout(context),
                )
              else if (isThermalEnabled)
                _buildBadge(
                  context,
                  icon: Icons.print_outlined,
                  iconBg: const Color(0xFFFEF3C7),
                  iconColor: const Color(0xFFD97706),
                  title: 'Thermal Format: $paperSize',
                  subtitle: '$thermalLayout Receipt · ESC/POS Ready',
                  onTap: () => _openThermalSettings(context),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBadge(
    BuildContext context, {
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 16, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  void _handleChangeTap(BuildContext context, OnboardingPreferences prefs) {
    if (onChangeLayout != null) {
      onChangeLayout!();
      return;
    }

    if (prefs.billingType == BillingType.both) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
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
                  const SizedBox(height: 18),
                  const Text(
                    'Customize Output Formats',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose which format settings you would like to edit',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 20),
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: Color(0xFFEFF6FF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.description_outlined, color: Color(0xFF0F3E99)),
                      ),
                      title: const Text('Invoice Layout & Templates', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      subtitle: Text('Currently: ${prefs.invoiceLayout} Layout', style: const TextStyle(fontSize: 13)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(bottomSheetContext).pop();
                        _openInvoiceLayout(context);
                      },
                    ),
                  ),
                  const Divider(),
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEF3C7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.print_outlined, color: Color(0xFFD97706)),
                      ),
                      title: const Text('Thermal Printer & Receipt Format', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      subtitle: Text('Currently: ${prefs.paperSize} · ${prefs.thermalLayout}', style: const TextStyle(fontSize: 13)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(bottomSheetContext).pop();
                        _openThermalSettings(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } else if (prefs.billingType == BillingType.thermal) {
      _openThermalSettings(context);
    } else {
      _openInvoiceLayout(context);
    }
  }

  void _openInvoiceLayout(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SelectInvoiceLayoutPage(),
      ),
    );
  }

  void _openThermalSettings(BuildContext context) {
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
  }
}
