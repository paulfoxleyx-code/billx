import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../../../business_operations/presentation/widgets/vertical_party_profile_section.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../domain/entities/party_item.dart';
import 'edit_party_page.dart';

class PartyTransactionItem {
  final String invoiceNumber;
  final String dateAndStatus;
  final String amount;

  const PartyTransactionItem({
    required this.invoiceNumber,
    required this.dateAndStatus,
    required this.amount,
  });
}

class PartyDetailsPage extends StatefulWidget {
  final PartyItem party;
  final double? totalBilled;
  final double? totalReceived;
  final List<PartyTransactionItem>? transactions;

  const PartyDetailsPage({
    super.key,
    required this.party,
    this.totalBilled,
    this.totalReceived,
    this.transactions,
  });

  @override
  State<PartyDetailsPage> createState() => _PartyDetailsPageState();
}

class _PartyDetailsPageState extends State<PartyDetailsPage> {
  CosmeticsPartyProfile? _beautyProfile;

  @override
  void initState() {
    super.initState();
    _loadBeautyProfile();
  }

  Future<void> _loadBeautyProfile() async {
    try {
      final profile = await InjectionContainer.cosmeticsMetadataStore
          .getPartyProfile(widget.party.id);
      if (!mounted) return;
      setState(() => _beautyProfile = profile);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Party Details',
              subtitle: widget.party.name,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false),
          tablet: (context) => _buildConstrained(context, isDesktop: false),
          desktop: (context) => _buildConstrained(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: _buildContent(context, isDesktop: isDesktop, showHeader: false),
      ),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, bool showHeader = true}) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            _buildHeader(context),
            const SizedBox(height: 28),
          ],
          Text(_formatCurrency(widget.party.balance), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Outstanding balance', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 18),
          _buildStatusChip(),
          const SizedBox(height: 20),
          Text(widget.party.name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          if (widget.party.phoneNumber.isNotEmpty)
            Text(widget.party.phoneNumber, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
          if ((widget.party.businessAddress ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(widget.party.businessAddress!, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
          ],
          const SizedBox(height: 20),
          Text('Client summary', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 12),
          _detailRow('Total billed', widget.totalBilled != null ? _formatCurrency(widget.totalBilled!) : '₹0'),
          _detailRow('Total received', widget.totalReceived != null ? _formatCurrency(widget.totalReceived!) : '₹0'),
          _buildCosmeticsProfileSection(context),
          Builder(
            builder: (ctx) {
              final prefs = tryReadOnboardingPreferences(ctx, listen: true);
              if (prefs == null ||
                  CosmeticsFeatureGate.isActiveForContext(ctx, listen: true)) {
                return const SizedBox.shrink();
              }
              final spec = BusinessVerticalCatalog.resolve(
                businessType: prefs.businessType,
                category: prefs.businessCategory,
                isCustomCategory: prefs.isCustomCategory,
              );
              return VerticalPartyProfileSection(
                partyId: widget.party.id,
                spec: spec,
              );
            },
          ),
          const SizedBox(height: 8),
          Text('Transactions', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 16),
          if ((widget.transactions ?? []).isNotEmpty)
            ...widget.transactions!.map((t) => _transactionRow(t.invoiceNumber, t.dateAndStatus, t.amount))
          else
            Text('No transactions yet', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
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
              Text('Party Details', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text(widget.party.name, style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text(widget.party.status.displayName, style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _transactionRow(String invoice, String subtitle, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invoice, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 5),
                Text(subtitle, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
              ],
            ),
          ),
          Text(amount, style: AppTextStyles.cardTitle.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          const Icon(Icons.chevron_right, size: 22),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => EditPartyPage(party: widget.party)),
                  );
                  await _loadBeautyProfile();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Edit Party', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Payment recording opened'), behavior: SnackBarBehavior.floating),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Record Payment', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCosmeticsProfileSection(BuildContext context) {
    if (!CosmeticsFeatureGate.isActiveForContext(context, listen: true)) {
      return const SizedBox.shrink();
    }
    final profile = _beautyProfile;
    return Container(
      key: const ValueKey('party_details_cosmetics_card'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12, bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF2F8),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: const Color(0xFFFBCFE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.face_retouching_natural_outlined,
                size: 18,
                color: Color(0xFFBE185D),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Beauty Profile & Shade History',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (profile == null || !profile.hasDetails)
            const Text(
              'Tap Edit Party to save skin type, preferred brands & shade notes, or complete a bill to log purchased shades automatically.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            )
          else ...[
            if (profile.skinType.trim().isNotEmpty)
              _detailRow('Skin / Hair type', profile.skinType.trim()),
            if (profile.preferredBrands.trim().isNotEmpty)
              _detailRow('Preferred brands', profile.preferredBrands.trim()),
            if (profile.shadeNotes.trim().isNotEmpty)
              _detailRow('Shade / Allergy notes', profile.shadeNotes.trim()),
            if (profile.shadeHistory.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Purchased Shades',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              ...profile.shadeHistory.map((rec) {
                final dotColor = CosmeticsProductMeta.parseHexColor(rec.shadeHex);
                final dateText = DateFormat('d MMM yyyy').format(rec.purchasedAt);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      if (dotColor != null) ...[
                        Container(
                          width: 11,
                          height: 11,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                        ),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.productName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              [
                                if (rec.brand.trim().isNotEmpty) rec.brand.trim(),
                                if (rec.shadeName.trim().isNotEmpty)
                                  rec.shadeName.trim(),
                                rec.invoiceNumber,
                                dateText,
                              ].join(' · '),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ],
      ),
    );
  }

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(0);
    return '₹${formatted.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';
  }
}
