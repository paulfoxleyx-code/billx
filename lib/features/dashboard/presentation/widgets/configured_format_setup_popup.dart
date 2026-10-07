import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_event.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/invoice_layout_page.dart';
import '../../../account/presentation/pages/select_invoice_layout_page.dart';
import '../../../account/presentation/pages/thermal_printer_settings_page.dart';

/// Shows the Configured Format Setup as a modal popup screen (bottom sheet on mobile, dialog on tablet/desktop).
Future<void> showConfiguredFormatSetupPopup(
  BuildContext context, {
  VoidCallback? onChangeLayout,
  VoidCallback? onDismiss,
}) {
  // Prevent showing duplicate popups concurrently
  if (ConfiguredFormatSetupPopup.isShowing) {
    return Future.value();
  }
  ConfiguredFormatSetupPopup.isShowing = true;

  final isTabletDesktop = MediaQuery.of(context).size.width >= 600;

  AccountBloc? accountBloc;
  try {
    accountBloc = context.read<AccountBloc>();
  } catch (_) {
    // AccountBloc not in current scope
  }

  Widget buildPopupContent() {
    final popup = ConfiguredFormatSetupPopup(
      onChangeLayout: onChangeLayout,
      onDismiss: onDismiss,
    );
    if (accountBloc != null) {
      return BlocProvider.value(
        value: accountBloc,
        child: popup,
      );
    }
    return popup;
  }

  void markDismissedAndSeen() {
    ConfiguredFormatSetupPopup.isShowing = false;
    ConfiguredFormatSetupPopup.hasDismissedSession = true;
    if (accountBloc != null) {
      try {
        final state = accountBloc.state;
        if (state is AccountLoadedState && !state.preferences.hasSeenFormatSetupPopup) {
          accountBloc.add(
            SavePreferencesEvent(
              state.preferences.copyWith(hasSeenFormatSetupPopup: true),
            ),
          );
        }
      } catch (_) {}
    }
    onDismiss?.call();
  }

  if (isTabletDesktop) {
    return showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: buildPopupContent(),
        ),
      ),
    ).then((_) {
      markDismissedAndSeen();
    });
  }

  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => buildPopupContent(),
  ).then((_) {
    markDismissedAndSeen();
  });
}

/// Modal popup screen displaying the merchant's configured format setup.
class ConfiguredFormatSetupPopup extends StatelessWidget {
  static bool hasDismissedSession = false;
  static bool isShowing = false;

  static void resetSessionState() {
    hasDismissedSession = false;
    isShowing = false;
  }

  final VoidCallback? onChangeLayout;
  final VoidCallback? onDismiss;

  const ConfiguredFormatSetupPopup({
    super.key,
    this.onChangeLayout,
    this.onDismiss,
  });

  void _dismissAndMarkSeen(BuildContext context) {
    isShowing = false;
    hasDismissedSession = true;
    try {
      final accountBloc = context.read<AccountBloc>();
      final state = accountBloc.state;
      if (state is AccountLoadedState) {
        accountBloc.add(
          SavePreferencesEvent(
            state.preferences.copyWith(hasSeenFormatSetupPopup: true),
          ),
        );
      }
    } catch (_) {}
    Navigator.of(context).pop();
    onDismiss?.call();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isTabletDesktop = mediaQuery.size.width >= 600;
    final maxHeight = mediaQuery.size.height * 0.85;

    OnboardingPreferences prefs = const OnboardingPreferences();
    try {
      final state = context.watch<AccountBloc>().state;
      if (state is AccountLoadedState) {
        prefs = state.preferences;
      }
    } catch (_) {
      // Fallback defaults
    }

    final isInvoiceEnabled = prefs.billingType.isInvoiceEnabled;
    final isThermalEnabled = prefs.billingType.isThermalEnabled;
    final isBoth = isInvoiceEnabled && isThermalEnabled;
    final layoutName = prefs.invoiceLayout;
    final paperSize = prefs.paperSize;
    final thermalLayout = prefs.thermalLayout;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: isTabletDesktop
            ? BorderRadius.circular(20.0)
            : const BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDBEAFE)),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: Color(0xFF0F3E99),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Configured Format Setup',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Active billing format configured for your store',
                        style: AppTextStyles.cardSubtitle.copyWith(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 22),
                  onPressed: () => _dismissAndMarkSeen(context),
                  tooltip: 'Close',
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Format cards
            if (isInvoiceEnabled) ...[
              _buildFormatTile(
                context,
                icon: Icons.description_outlined,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: const Color(0xFF0F3E99),
                title: 'Invoice Layout: $layoutName',
                subtitle: 'A4 / PDF Format · Tax Invoice',
                onTap: () {
                  _dismissAndMarkSeen(context);
                  if (onChangeLayout != null) {
                    onChangeLayout!();
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SelectInvoiceLayoutPage(),
                      ),
                    );
                  }
                },
              ),
              if (isBoth) const SizedBox(height: 10),
            ],

            if (isThermalEnabled) ...[
              _buildFormatTile(
                context,
                icon: Icons.print_outlined,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFFD97706),
                title: 'Thermal Format: $paperSize',
                subtitle: '$thermalLayout Receipt · ESC/POS Ready',
                onTap: () {
                  _dismissAndMarkSeen(context);
                  if (onChangeLayout != null) {
                    onChangeLayout!();
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ThermalPrinterSettingsPage(),
                      ),
                    );
                  }
                },
              ),
            ],
            const SizedBox(height: 22),

            // Got It Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => _dismissAndMarkSeen(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Got it',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Secondary Settings Link
            Center(
              child: TextButton(
                onPressed: () {
                  _dismissAndMarkSeen(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const InvoiceLayoutPage(),
                    ),
                  );
                },
                child: const Text(
                  'Customize all formats in Settings',
                  style: TextStyle(
                    color: Color(0xFF0F3E99),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildFormatTile(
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
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_outlined, size: 12, color: Color(0xFF0F3E99)),
                  SizedBox(width: 4),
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
          ],
        ),
      ),
    );
  }
}
