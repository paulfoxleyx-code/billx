import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../quick_bill/domain/entities/customer_selection.dart';
import '../../domain/entities/party_item.dart';
import '../bloc/parties_bloc.dart';
import '../bloc/parties_state.dart';
import '../widgets/select_party_tile.dart';
import 'add_party_page.dart';

/// Dedicated Select Party screen matching the Figma design screenshot.
class SelectPartyPage extends StatefulWidget {
  final ValueChanged<CustomerSelection>? onSelect;

  const SelectPartyPage({
    super.key,
    this.onSelect,
  });

  @override
  State<SelectPartyPage> createState() => _SelectPartyPageState();
}

class _SelectPartyPageState extends State<SelectPartyPage> {
  late final TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onCustomerChosen(CustomerSelection customer) {
    if (widget.onSelect != null) {
      widget.onSelect!(customer);
    }
    Navigator.of(context).pop(customer);
  }

  void _onWalkInTapped() {
    _onCustomerChosen(
      const CustomerSelection(
        id: 'walk_in',
        name: 'Walk-in Customer',
        description: 'Counter sale',
        isWalkIn: true,
      ),
    );
  }

  void _onPartyTapped(PartyItem party) {
    _onCustomerChosen(
      CustomerSelection(
        id: party.id,
        name: party.name,
        description: party.phoneNumber,
        isWalkIn: false,
      ),
    );
  }

  Future<void> _onAddNewPartyTapped() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddPartyPage()),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    // If PartiesBloc is not above in widget tree, provide it from DI container
    Widget content;
    try {
      BlocProvider.of<PartiesBloc>(context);
      content = _buildScaffold(context);
    } catch (_) {
      content = BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: Builder(
          builder: (ctx) => _buildScaffold(ctx),
        ),
      );
    }
    return content;
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: !context.isMobile
          ? const CommonAppBar(
              title: 'Select Party',
              subtitle: 'Choose who you are billing',
              showBackButton: true,
              backgroundColor: AppColors.scaffoldBackground,
            )
          : null,
      body: SafeArea(
        top: context.isMobile,
        child: ResponsiveLayout(
          mobile: (ctx) => _buildMobileView(ctx),
          tablet: (ctx) => _buildTabletDesktopView(ctx, isDesktop: false),
          desktop: (ctx) => _buildTabletDesktopView(ctx, isDesktop: true),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(
            Icons.chevron_left,
            size: 28,
            color: AppColors.textPrimary,
          ),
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
              Text(
                'Select Party',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Choose who you are billing',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        children: [
          const Icon(
            Icons.search,
            color: Color(0xFF94A3B8),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
              style: AppTextStyles.cardSubtitle.copyWith(
                fontSize: 15,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                hintText: 'Search name or phone',
                hintStyle: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 15,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              child: const Icon(
                Icons.close,
                size: 18,
                color: Color(0xFF94A3B8),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickSaleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Sale',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: _onWalkInTapped,
          borderRadius: AppDimensions.borderRadiusLarge,
          child: Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF4FF),
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
            alignment: Alignment.center,
            child: Text(
              'Walk-in Customer',
              style: AppTextStyles.actionButtonText.copyWith(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentCustomersSection(List<PartyItem> parties) {
    final filtered = parties.where((p) {
      if (_searchQuery.isEmpty) return true;
      return p.name.toLowerCase().contains(_searchQuery) ||
          p.phoneNumber.replaceAll(' ', '').contains(_searchQuery.replaceAll(' ', ''));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Customers',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24.0),
            child: Center(
              child: Text(
                'No matching customers found',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const Divider(
              color: Color(0xFFF1F5F9),
              height: 1,
              thickness: 1,
            ),
            itemBuilder: (context, index) {
              final party = filtered[index];
              return SelectPartyTile(
                party: party,
                onTap: () => _onPartyTapped(party),
              );
            },
          ),
      ],
    );
  }

  Widget _buildAddNewPartyButton() {
    return InkWell(
      onTap: _onAddNewPartyTapped,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF4FF),
          borderRadius: AppDimensions.borderRadiusLarge,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.add,
              color: AppColors.primaryBlue,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              'Add new party',
              style: AppTextStyles.actionButtonText.copyWith(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<PartyItem> parties, {bool showHeader = true}) {
    final hasParties = parties.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader) ...[
          const SizedBox(height: 6),
          _buildHeader(context),
          const SizedBox(height: 20),
        ],
        if (hasParties) ...[
          _buildSearchBar(),
          const SizedBox(height: 24),
        ],
        _buildQuickSaleSection(),
        const SizedBox(height: 24),
        if (hasParties) ...[
          _buildRecentCustomersSection(parties),
          const SizedBox(height: 24),
        ],
        _buildAddNewPartyButton(),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return BlocBuilder<PartiesBloc, PartiesState>(
      builder: (context, state) {
        final parties = state is PartiesLoadedState ? state.allParties : <PartyItem>[];
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppDimensions.screenPaddingMobile,
          child: _buildContent(context, parties),
        );
      },
    );
  }

  Widget _buildTabletDesktopView(BuildContext context, {required bool isDesktop}) {
    return BlocBuilder<PartiesBloc, PartiesState>(
      builder: (context, state) {
        final parties = state is PartiesLoadedState ? state.allParties : <PartyItem>[];
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isDesktop ? 860 : 720,
            ),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : 24,
                vertical: 24,
              ),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: _buildContent(context, parties, showHeader: false),
              ),
            ),
          ),
        );
      },
    );
  }
}
