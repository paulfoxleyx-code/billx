import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../domain/entities/party_item.dart';
import '../bloc/parties_bloc.dart';
import '../bloc/parties_event.dart';

class EditPartyPage extends StatefulWidget {
  final PartyItem party;

  const EditPartyPage({
    super.key,
    required this.party,
  });

  @override
  State<EditPartyPage> createState() => _EditPartyPageState();
}

class _EditPartyPageState extends State<EditPartyPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _pinController;
  late final TextEditingController _gstinController;
  late final TextEditingController _termsController;

  @override
  void initState() {
    super.initState();
    final party = widget.party;
    _nameController = TextEditingController(text: party.name);
    _phoneController = TextEditingController(text: party.phoneNumber);
    _emailController = TextEditingController(text: party.email ?? 'rahul@example.com');
    _addressController = TextEditingController(text: party.businessAddress ?? 'Irinjalakuda, Kerala');
    _pinController = TextEditingController(text: party.pinCode ?? '680121');
    _gstinController = TextEditingController(text: party.gstin ?? 'Not registered');
    _termsController = TextEditingController(text: party.paymentTerms ?? '7 days');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _pinController.dispose();
    _gstinController.dispose();
    _termsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false),
          tablet: (context) => _buildContent(isDesktop: false),
          desktop: (context) => _buildContent(isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent({required bool isDesktop}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 28),
          _fieldLabel('Party name'),
          _field(_nameController),
          _fieldLabel('Mobile number'),
          _field(_phoneController),
          _fieldLabel('Email'),
          _field(_emailController),
          _fieldLabel('Billing address'),
          _field(_addressController),
          _fieldLabel('PIN code'),
          _field(_pinController),
          _fieldLabel('GSTIN'),
          _field(_gstinController),
          _fieldLabel('Payment terms'),
          _field(
            _termsController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveParty(),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: content));
    }
    return content;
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
              Text('Edit Party', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Update client information', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _field(
    TextEditingController controller, {
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        textInputAction: textInputAction ?? TextInputAction.next,
        onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
      ),
    );
  }

  void _saveParty() {
    final name = _nameController.text.trim();
    final words = name.split(' ').where((word) => word.isNotEmpty).toList();
    final initials = words.length > 1
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : name.length).toUpperCase();
    context.read<PartiesBloc>().add(UpdatePartyEvent(PartyItem(
      id: widget.party.id,
      name: name,
      phoneNumber: _phoneController.text.trim(),
      initials: initials,
      balance: widget.party.balance,
      status: widget.party.status,
      businessAddress: _addressController.text.trim(),
      gstin: _gstinController.text.trim(),
      email: _emailController.text.trim(),
      pinCode: _pinController.text.trim(),
      paymentTerms: _termsController.text.trim(),
    )));
    Navigator.of(context).pop();
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saveParty,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Save Party', style: AppTextStyles.actionButtonText),
          ),
        ),
      ),
    );
  }
}
