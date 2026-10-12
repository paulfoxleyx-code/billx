import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../domain/entities/party_item.dart';
import '../bloc/parties_bloc.dart';
import '../bloc/parties_event.dart';
import '../widgets/add_party_bottom_bar.dart';
import '../widgets/add_party_text_field.dart';

/// Dedicated Add Party page matching Figma design screenshot.
class AddPartyPage extends StatefulWidget {
  const AddPartyPage({super.key});

  @override
  State<AddPartyPage> createState() => _AddPartyPageState();
}

class _AddPartyPageState extends State<AddPartyPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _gstinController;
  late final TextEditingController _balanceController;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _gstinController = TextEditingController();
    _balanceController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _onSaveParty() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();
    final gstin = _gstinController.text.trim();
    final balanceText = _balanceController.text.trim().replaceAll('₹', '').replaceAll(',', '');
    final balance = double.tryParse(balanceText) ?? 0.0;

    if (name.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter party name';
      });
      return;
    }

    if (phone.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter mobile number';
      });
      return;
    }

    // Generate Initials
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    final initials = words.length >= 2
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : (name.length >= 2
            ? name.substring(0, 2).toUpperCase()
            : name.toUpperCase());

    final formattedPhone = phone.startsWith('+91')
        ? phone
        : '+91 $phone';

    final newParty = PartyItem(
      id: 'party_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      phoneNumber: formattedPhone,
      initials: initials,
      balance: balance,
      status: balance == 0.0 ? PartyStatus.settled : PartyStatus.owesYou,
      businessAddress: address.isNotEmpty ? address : null,
      gstin: gstin.isNotEmpty ? gstin : null,
    );

    context.read<PartiesBloc>().add(AddPartyEvent(newParty));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (ctx) => _buildMobileView(ctx),
          tablet: (ctx) => _buildTabletDesktopView(ctx, isDesktop: false),
          desktop: (ctx) => _buildTabletDesktopView(ctx, isDesktop: true),
        ),
      ),
      bottomNavigationBar: AddPartyBottomBar(
        onCancel: () => Navigator.of(context).maybePop(),
        onSave: _onSaveParty,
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
                'Add Party',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Save a client for faster billing',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: Color(0xFFE2E8F0),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            'AV',
            style: AppTextStyles.navLabel.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFF87171)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 18, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 1. Party Name
        AddPartyTextField(
          label: 'Party name',
          placeholder: 'e.g. Kavya Traders',
          controller: _nameController,
          onChanged: (_) {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
        ),
        const SizedBox(height: 18),

        // 2. Mobile Number
        AddPartyTextField(
          label: 'Mobile number',
          prefixText: '+91',
          placeholder: 'Enter 10-digit number',
          keyboardType: TextInputType.phone,
          controller: _phoneController,
          onChanged: (_) {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
        ),
        const SizedBox(height: 18),

        // 3. Business Address (optional)
        AddPartyTextField(
          label: 'Business address (optional)',
          placeholder: 'Street, city and PIN code',
          controller: _addressController,
        ),
        const SizedBox(height: 18),

        // 4. GSTIN (optional)
        AddPartyTextField(
          label: 'GSTIN (optional)',
          placeholder: 'Enter GSTIN',
          controller: _gstinController,
        ),
        const SizedBox(height: 18),

        // 5. Opening Balance (optional)
        AddPartyTextField(
          label: 'Opening balance (optional)',
          placeholder: '₹0.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: _balanceController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSaveParty(),
        ),
        const SizedBox(height: 8),

        // Helper Note
        Text(
          'Use ₹0 for clients with no pending balance.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          _buildHeader(context),
          const SizedBox(height: 28),
          _buildFormFields(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildTabletDesktopView(BuildContext context, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 680 : 560,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 24),
                _buildFormFields(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
