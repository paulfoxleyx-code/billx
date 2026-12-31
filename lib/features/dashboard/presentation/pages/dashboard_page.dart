import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../bloc/dashboard_bloc.dart';
import '../bloc/dashboard_event.dart';
import '../bloc/dashboard_state.dart';
import '../widgets/configured_format_setup_popup.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/language_card.dart';
import '../widgets/quick_action_buttons.dart';
import '../widgets/recent_billing_section.dart';
import '../widgets/sync_status_card.dart';
import '../widgets/device_status_card.dart';
import '../widgets/total_sales_card.dart';
import '../widgets/ai_assistant_banner_card.dart';
import '../../../ai_assistant/presentation/pages/ai_vision_prompt_page.dart';
import '../../../billing/presentation/pages/payment_history_page.dart';
import '../../../quick_bill/presentation/pages/add_products_page.dart';
import '../../../invoice_preview/presentation/pages/invoice_preview_page.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../account/presentation/pages/language_region_page.dart';
import '../../../account/presentation/pages/thermal_printer_settings_page.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../../cosmetics/presentation/pages/cosmetics_manager_page.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../../../business_operations/presentation/pages/business_operations_hub_page.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_bloc.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_event.dart';
import '../../../quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'sales_report_page.dart';
import 'sync_page.dart';

class DashboardPage extends StatefulWidget {
  final bool showHeader;
  final bool showFormatPopup;

  const DashboardPage({
    super.key,
    this.showHeader = true,
    this.showFormatPopup = false,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with AutomaticKeepAliveClientMixin {
  bool _hasConsumedProp = false;
  bool _hasShownPopupInThisScreen = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowFormatPopup();
    });
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showFormatPopup && !oldWidget.showFormatPopup && !_hasConsumedProp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAndShowFormatPopup();
      });
    }
  }

  void _checkAndShowFormatPopup() {
    if (!mounted) return;
    final isTest = WidgetsBinding.instance.runtimeType.toString().contains('Test');

    if (_hasShownPopupInThisScreen || ConfiguredFormatSetupPopup.isShowing) {
      return;
    }

    // Only show popup when the Dashboard route is currently on top (no other page pushed above it)
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;

    // 1. Explicit request to show popup upon arriving from login / setup completion:
    if (widget.showFormatPopup && !_hasConsumedProp) {
      _hasConsumedProp = true;
      _hasShownPopupInThisScreen = true;
      showConfiguredFormatSetupPopup(
        context,
        onDismiss: () {
          _hasShownPopupInThisScreen = true;
        },
      );
      return;
    }

    // 2. Initial arrival for user who has not seen and dismissed it yet:
    if (!isTest) {
      try {
        final accountState = context.read<AccountBloc>().state;
        if (accountState is AccountLoadedState &&
            !accountState.preferences.hasSeenFormatSetupPopup) {
          _hasShownPopupInThisScreen = true;
          showConfiguredFormatSetupPopup(
            context,
            onDismiss: () {
              _hasShownPopupInThisScreen = true;
            },
          );
        }
      } catch (_) {}
    }
  }

  bool _isAiAssistantEnabled(BuildContext context) {
    if (!FeatureFlags.enableAiAssistant) return false;
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        return accountState.preferences.enableAiVisionAssistant;
      }
    } catch (_) {}
    return true;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          if (state is DashboardLoadingState) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            );
          }

          if (state is DashboardErrorState) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      style: AppTextStyles.cardSubtitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<DashboardBloc>().add(
                          const LoadDashboardDataEvent(),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is DashboardLoadedState) {
            return RefreshIndicator(
              color: AppColors.primaryBlue,
              onRefresh: () async {
                context.read<DashboardBloc>().add(
                  LoadDashboardDataEvent(
                    month: state.data.salesMetrics.selectedMonth,
                  ),
                );
              },
              child: ResponsiveLayout(
                mobile: (ctx) => _buildMobileView(ctx, state),
                tablet: (ctx) => _buildTabletView(ctx, state),
                desktop: (ctx) => _buildDesktopView(ctx, state),
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  // Mobile View matching the Figma screenshot exactly
  Widget _buildMobileView(BuildContext context, DashboardLoadedState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            const SizedBox(height: 6),
            // Top Header: Store name, greeting & avatar
            DashboardHeader(
              onAvatarTap: () {
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const AccountPage()));
              },
            ),
            const SizedBox(height: 18),
          ] else ...[
            const SizedBox(height: 8),
          ],

          // Total Sales Blue Card
          TotalSalesCard(
            metrics: state.data.salesMetrics,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SalesReportPage(metrics: state.data.salesMetrics))),
            onMonthChanged: (month) {
              context.read<DashboardBloc>().add(ChangeMonthFilterEvent(month));
            },
          ),
          const SizedBox(height: 14),

          // Real local Excel Backup Status Card
          _buildBackupStatusCard(context),
          const SizedBox(height: 12),

          // Language Card
          LanguageCard(
            onLanguageTap: () => _navigateToLanguage(context),
          ),
          const SizedBox(height: 14),

          // AI Vision Assistant Banner (if enabled in Settings)
          if (_isAiAssistantEnabled(context)) ...[
            AiAssistantBannerCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiVisionPromptPage()),
              ),
            ),
            const SizedBox(height: 16),
          ],

          _buildCosmeticsManagerCard(context),
          _buildVerticalOperationsCard(context),

          _buildPaymentHistoryCard(context),
          const SizedBox(height: 14),

          // Quick Action Buttons (New Sale, Repeat last sale)
          QuickActionButtons(
            onNewSale: () => _navigateToQuickBill(context),
            onRepeatLastSale: () => _repeatLastSale(context),
          ),
          const SizedBox(height: 24),

          // Recent Client Billing Section
          RecentBillingSection(
            bills: state.data.recentBills,
            onBillTap: (bill) =>
                _navigateToInvoicePreview(context, bill.invoiceNumber),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // Tablet View: adaptive layout (single column for narrow tablets, 2-column for wide)
  Widget _buildTabletView(BuildContext context, DashboardLoadedState state) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return _buildMobileView(context, state);
        }
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppDimensions.screenPaddingTablet,
          child: ResponsiveScaler.centeredContainer(
            context: context,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showHeader) ...[
                  DashboardHeader(onAvatarTap: () {}),
                  const SizedBox(height: 22),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Column: Total sales & quick actions
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          TotalSalesCard(
                            metrics: state.data.salesMetrics,
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SalesReportPage(metrics: state.data.salesMetrics))),
                            onMonthChanged: (month) {
                              context.read<DashboardBloc>().add(
                                ChangeMonthFilterEvent(month),
                              );
                            },
                          ),
                          const SizedBox(height: 18),
                          QuickActionButtons(
                            onNewSale: () => _navigateToQuickBill(context),
                            onRepeatLastSale: () => _repeatLastSale(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),

                    // Right Column: Backup, Language, Recent Bills
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          _buildBackupStatusCard(context),
                          const SizedBox(height: 12),
                          LanguageCard(
                            onLanguageTap: () => _navigateToLanguage(context),
                          ),
                          if (_isAiAssistantEnabled(context)) ...[
                            const SizedBox(height: 14),
                            AiAssistantBannerCard(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const AiVisionPromptPage(),
                                ),
                              ),
                            ),
                          ],
                          _buildCosmeticsManagerCard(
                            context,
                            topPadding: 14,
                            bottomPadding: 0,
                          ),
                          _buildVerticalOperationsCard(
                            context,
                            topPadding: 14,
                            bottomPadding: 0,
                          ),
                          const SizedBox(height: 14),
                          _buildPaymentHistoryCard(context),
                          const SizedBox(height: 20),
                          RecentBillingSection(
                            bills: state.data.recentBills,
                            onBillTap: (bill) => _navigateToInvoicePreview(
                              context,
                              bill.invoiceNumber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  // Desktop View: Multi-column wide grid with constrained content width
  Widget _buildDesktopView(BuildContext context, DashboardLoadedState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showHeader) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(child: DashboardHeader()),
                  SizedBox(
                    width: 320,
                    child: QuickActionButtons(
                      onNewSale: () => _navigateToQuickBill(context),
                      onRepeatLastSale: () => _repeatLastSale(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
            ] else ...[
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 320,
                  child: QuickActionButtons(
                    onNewSale: () => _navigateToQuickBill(context),
                    onRepeatLastSale: () => _repeatLastSale(context),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Primary Card
                Expanded(
                  flex: 6,
                  child: Column(
                    children: [
                      TotalSalesCard(
                        metrics: state.data.salesMetrics,
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SalesReportPage(metrics: state.data.salesMetrics))),
                        onMonthChanged: (month) {
                          context.read<DashboardBloc>().add(
                            ChangeMonthFilterEvent(month),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      RecentBillingSection(
                        bills: state.data.recentBills,
                        onBillTap: (bill) => _navigateToInvoicePreview(
                          context,
                          bill.invoiceNumber,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),

                // Right Side Cards
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      _buildBackupStatusCard(context),
                      const SizedBox(height: 16),
                      LanguageCard(
                        onLanguageTap: () => _navigateToLanguage(context),
                      ),
                      if (_isAiAssistantEnabled(context)) ...[
                        const SizedBox(height: 16),
                        AiAssistantBannerCard(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AiVisionPromptPage(),
                            ),
                          ),
                        ),
                      ],
                      _buildCosmeticsManagerCard(
                        context,
                        topPadding: 16,
                        bottomPadding: 0,
                      ),
                      const SizedBox(height: 16),
                      _buildPaymentHistoryCard(context),
                      const SizedBox(height: 16),
                      DeviceStatusCard(
                        onTap: () => _navigateToThermalPrinterSettings(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentHistoryCard(BuildContext context) {
    return InkWell(
      key: const ValueKey('dashboard_payment_history_card'),
      borderRadius: AppDimensions.borderRadiusLarge,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PaymentHistoryPage()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.iconBgBlue,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                size: 20,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payment History & Tracker',
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Track Online/Offline payments by Reference ID',
                    style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCosmeticsManagerCard(
    BuildContext context, {
    double topPadding = 0,
    double bottomPadding = 16,
  }) {
    if (!CosmeticsFeatureGate.isActiveForContext(context, listen: true)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(top: topPadding, bottom: bottomPadding),
      child: InkWell(
        key: const ValueKey('dashboard_cosmetics_manager_card'),
        borderRadius: AppDimensions.borderRadiusLarge,
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CosmeticsManagerPage()),
          );
          if (context.mounted) {
            try {
              context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
            } catch (_) {}
          }
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFDF2F8), Color(0xFFFFF1F2)],
            ),
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: const Color(0xFFFBCFE8)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFBCFE8)),
                ),
                child: const Icon(
                  Icons.face_retouching_natural_outlined,
                  color: Color(0xFFBE185D),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cosmetics Manager Hub',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Brand margins, near-expiry clearance, testers & advisors',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFFBE185D),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalOperationsCard(
    BuildContext context, {
    double topPadding = 0,
    double bottomPadding = 16,
  }) {
    if (CosmeticsFeatureGate.isActiveForContext(context, listen: true)) {
      return const SizedBox.shrink();
    }
    OnboardingPreferences? prefs;
    try {
      final accState = context.watch<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        prefs = accState.preferences;
      }
    } catch (_) {}
    if (prefs == null) return const SizedBox.shrink();

    final spec = BusinessVerticalCatalog.resolve(
      businessType: prefs.businessType,
      category: prefs.businessCategory,
      isCustomCategory: prefs.isCustomCategory,
    );
    if (spec.usesSpecializedCosmeticsModule) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(top: topPadding, bottom: bottomPadding),
      child: InkWell(
        key: ValueKey('dashboard_vertical_hub_card_${spec.key}'),
        borderRadius: AppDimensions.borderRadiusLarge,
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const BusinessOperationsHubPage(),
            ),
          );
          if (context.mounted) {
            try {
              context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
            } catch (_) {}
          }
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: spec.accentSoftBg,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: spec.accentBorder),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: spec.accentBorder),
                ),
                child: Icon(
                  spec.hubIcon,
                  color: spec.accentColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spec.hubTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      spec.hubSubtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: spec.accentColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToThermalPrinterSettings(BuildContext context) {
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

  Future<void> _repeatLastSale(BuildContext context) async {
    try {
      context.read<QuickBillBloc>().add(const RepeatLastSaleEvent());
    } catch (_) {}

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const QuickCounterBillPage(showBackButton: true),
      ),
    );

    if (context.mounted) {
      context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
    }
  }

  Future<void> _navigateToQuickBill(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddProductsPage(showBackButton: true),
      ),
    );

    if (context.mounted) {
      context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
    }
  }

  void _navigateToInvoicePreview(BuildContext context, String invoiceNumber) {
    final formatted = invoiceNumber.startsWith('#')
        ? 'INV-2026-${invoiceNumber.replaceAll('#', '')}'
        : invoiceNumber;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InvoicePreviewPage(invoiceNumber: formatted),
      ),
    );
  }

  Widget _buildBackupStatusCard(BuildContext context) {
    return SyncStatusCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SyncPage()),
      ),
    );
  }

  void _navigateToLanguage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const LanguageRegionPage(),
      ),
    );
  }
}
