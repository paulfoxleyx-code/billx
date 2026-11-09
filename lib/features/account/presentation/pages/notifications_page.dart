import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';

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
  bool _dailySalesSummary = false;
  bool _adminAnnouncements = true;

  late String _initialTiming;
  late bool _initialPaymentReceived;
  late bool _initialUpcomingDues;
  late bool _initialOverdueInvoices;
  late bool _initialLowStockAlerts;
  late bool _initialDailySalesSummary;
  late bool _initialAdminAnnouncements;

  @override
  void initState() {
    super.initState();
    _initialTiming = '';
    _initialPaymentReceived = true;
    _initialUpcomingDues = true;
    _initialOverdueInvoices = true;
    _initialLowStockAlerts = true;
    _initialDailySalesSummary = false;
    _initialAdminAnnouncements = true;

    _timingController = TextEditingController(text: _initialTiming);
    _paymentReceived = _initialPaymentReceived;
    _upcomingDues = _initialUpcomingDues;
    _overdueInvoices = _initialOverdueInvoices;
    _lowStockAlerts = _initialLowStockAlerts;
    _dailySalesSummary = _initialDailySalesSummary;
    _adminAnnouncements = _initialAdminAnnouncements;

    _timingController.addListener(_onFieldChanged);
  }

  bool _isSaving = false;

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _timingController.text.trim() != _initialTiming ||
        _paymentReceived != _initialPaymentReceived ||
        _upcomingDues != _initialUpcomingDues ||
        _overdueInvoices != _initialOverdueInvoices ||
        _lowStockAlerts != _initialLowStockAlerts ||
        _dailySalesSummary != _initialDailySalesSummary ||
        _adminAnnouncements != _initialAdminAnnouncements;
  }

  @override
  void dispose() {
    _timingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _isSaving) return;
        final discard = await UnsavedChangesDialog.show(context);
        if (discard && context.mounted) {
          _isSaving = true;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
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
        bottomNavigationBar: _buildBottomBar(context),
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
        _toggleRow('Low stock alerts', 'Notify when stock falls below its threshold', _lowStockAlerts, (value) => setState(() => _lowStockAlerts = value)),
        _toggleRow('Daily sales summary', 'Get a summary at the end of each day', _dailySalesSummary, (value) => setState(() => _dailySalesSummary = value)),
        const SizedBox(height: 20),
        Text('Admin & Cloud alerts (Firebase)', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _toggleRow(
          'Admin announcements',
          'Remote catalog, pricing, and system alerts via Firebase Cloud Messaging',
          _adminAnnouncements,
          (value) {
            setState(() => _adminAnnouncements = value);
            if (value) {
              InjectionContainer.notificationManager.subscribeToAdminTopic('admin_notifications');
            } else {
              InjectionContainer.notificationManager.unsubscribeFromAdminTopic('admin_notifications');
            }
          },
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () {
            InjectionContainer.notificationManager.notifyProductAdded(
              productName: 'Sample Basmati Rice 5kg',
              price: 499.00,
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

  void _savePreferences() {
    _initialTiming = _timingController.text;
    _initialPaymentReceived = _paymentReceived;
    _initialUpcomingDues = _upcomingDues;
    _initialOverdueInvoices = _overdueInvoices;
    _initialLowStockAlerts = _lowStockAlerts;
    _initialDailySalesSummary = _dailySalesSummary;
    _initialAdminAnnouncements = _adminAnnouncements;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notification preferences saved'), behavior: SnackBarBehavior.floating),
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
          onSubmitted: (_) => _savePreferences(),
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

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: context.isDesktop ? 860 : 720,
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _hasChanges ? _savePreferences : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.actionAmber,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
                disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
              ),
              child: Text('Save Preferences', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
            ),
          ),
        ),
      ),
    );
  }
}
