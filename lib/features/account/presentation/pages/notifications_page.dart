import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/notifications/firebase_notification_service.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late final TextEditingController _timingController;
  bool _paymentReceived = true;
  bool _upcomingDues = true;
  bool _overdueInvoices = true;
  bool _lowStockAlerts = true;
  bool _expiryAlerts = true;
  bool _dailySalesSummary = false;
  bool _adminAnnouncements = true;
  bool _showExpiryToggle = true;

  @override
  void initState() {
    super.initState();
    _timingController = TextEditingController(text: '');
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        _lowStockAlerts = accState.preferences.lowStockAlertsEnabled;
        _expiryAlerts = accState.preferences.expiryAlertsEnabled;
        _showExpiryToggle =
            accState.preferences.effectiveInventoryCapabilities.trackExpiryAndBatches;
      }
    } catch (_) {}
  }

  void _onLowStockAlertsChanged(bool value) {
    setState(() => _lowStockAlerts = value);
    try {
      final accountBloc = context.read<AccountBloc>();
      final accState = accountBloc.state;
      if (accState is AccountLoadedState) {
        accountBloc.add(
          SavePreferencesEvent(
            accState.preferences.copyWith(lowStockAlertsEnabled: value),
          ),
        );
      }
    } catch (_) {}
  }

  void _onExpiryAlertsChanged(bool value) {
    setState(() => _expiryAlerts = value);
    try {
      final accountBloc = context.read<AccountBloc>();
      final accState = accountBloc.state;
      if (accState is AccountLoadedState) {
        accountBloc.add(
          SavePreferencesEvent(
            accState.preferences.copyWith(expiryAlertsEnabled: value),
          ),
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Notifications',
              subtitle: 'Choose which updates you receive',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
    );
  }

  Widget _buildMobile() {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildHeader(), const SizedBox(height: 24), _buildContent()],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Notifications', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Choose which updates you receive', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Payment updates', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _toggleRow('Payment received', 'Notify when a payment is recorded', _paymentReceived, (value) => setState(() => _paymentReceived = value)),
        _toggleRow('Upcoming dues', 'Remind me before an invoice is due', _upcomingDues, (value) => setState(() => _upcomingDues = value)),
        _toggleRow('Overdue invoices', 'Daily summary of overdue balances', _overdueInvoices, (value) => setState(() => _overdueInvoices = value)),
        const SizedBox(height: 18),
        _field('Reminder timing', _timingController, hint: 'e.g. 1 day before the due date'),
        const SizedBox(height: 20),
        Text('Business & in-app alerts', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _toggleRow('Low stock alerts', 'Notify when stock falls below its threshold', _lowStockAlerts, _onLowStockAlertsChanged),
        if (_showExpiryToggle)
          _toggleRow(
            'Near-expiry & expired alerts',
            'Notify when product batches approach or pass their expiry date',
            _expiryAlerts,
            _onExpiryAlertsChanged,
          ),
        _toggleRow('Daily sales summary', 'Get a summary at the end of each day', _dailySalesSummary, (value) => setState(() => _dailySalesSummary = value)),
        const SizedBox(height: 20),
        Text('Admin & Cloud alerts (Firebase)', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _toggleRow(
          'Admin announcements',
          'Remote catalog, pricing, and system alerts via Firebase Cloud Messaging',
          _adminAnnouncements,
          (value) async {
            setState(() => _adminAnnouncements = value);
            final ok = value
                ? await InjectionContainer.notificationManager
                    .subscribeToAdminTopic('admin_notifications')
                : await InjectionContainer.notificationManager
                    .unsubscribeFromAdminTopic('admin_notifications');
            if (!mounted) return;
            if (!ok && FirebaseNotificationService.isSupportedPlatform) {
              setState(() => _adminAnnouncements = !value);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'No internet connection. Cloud alerts require internet.',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () {
            InjectionContainer.notificationManager.notifyProductAdded(
              productName: 'Sample Product',
              price: 0.0,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Test in-app notification sent to device tray!'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          icon: const Icon(Icons.notifications_active_outlined),
          label: const Text('Send Test In-App Notification'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _toggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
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


  Widget _field(String label, TextEditingController controller, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.cardSubtitle.copyWith(
              color: const Color(0xFF94A3B8),
            ),
            filled: true,
            fillColor: AppColors.searchBarBg,
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          ),
        ),
      ],
    );
  }

}
