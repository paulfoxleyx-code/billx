import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

class LanguageRegionPage extends StatefulWidget {
  const LanguageRegionPage({super.key});

  @override
  State<LanguageRegionPage> createState() => _LanguageRegionPageState();
}

class _LanguageRegionPageState extends State<LanguageRegionPage> {
  String _selectedLanguage = 'English';
  late final TextEditingController _countryController;
  late final TextEditingController _currencyController;

  late String _initialLanguage;
  late String _initialCountry;
  late String _initialCurrency;
  bool _isSaving = false;

  static const _languages = [
    ('English', 'Current language'),
    ('हिन्दी', 'Hindi'),
    ('മലയാളം', 'Malayalam'),
    ('தமிழ்', 'Tamil'),
  ];

  @override
  void initState() {
    super.initState();
    _initialLanguage = 'English';
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState && state.preferences.language.isNotEmpty) {
        _initialLanguage = state.preferences.language;
      }
    } catch (_) {}
    _initialCountry = '';
    _initialCurrency = '';

    _selectedLanguage = _initialLanguage;
    _countryController = TextEditingController(text: _initialCountry);
    _currencyController = TextEditingController(text: _initialCurrency);

    _countryController.addListener(_onFieldChanged);
    _currencyController.addListener(_onFieldChanged);
    _hydrateFromDataSourceIfNeeded();
  }

  Future<void> _hydrateFromDataSourceIfNeeded() async {
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState) return;
    } catch (_) {}
    try {
      final prefs =
          await InjectionContainer.preferencesLocalDataSource.getPreferences();
      if (!mounted) return;
      if (!_hasChanges && prefs.language.isNotEmpty) {
        setState(() {
          _initialLanguage = prefs.language;
          _selectedLanguage = prefs.language;
        });
      }
    } catch (_) {}
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _selectedLanguage != _initialLanguage ||
        _countryController.text.trim() != _initialCountry ||
        _currencyController.text.trim() != _initialCurrency;
  }

  @override
  void dispose() {
    _countryController.dispose();
    _currencyController.dispose();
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
                title: 'Language & Region',
                subtitle: 'Local formats for your business',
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
              Text('Language & Region', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Local formats for your business', style: AppTextStyles.greetingSubtitle),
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
        Text('Display language', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        ..._languages.map((language) => _languageRow(language.$1, language.$2)),
        const SizedBox(height: 20),
        Text('Regional formats', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _field('Country', _countryController, hint: 'e.g. India, United States'),
        const SizedBox(height: 18),
        _field(
          'Currency',
          _currencyController,
          hint: 'e.g. INR · Indian rupee, USD · US dollar',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _savePreferences(),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _languageRow(String language, String subtitle) {
    final selected = language == _selectedLanguage;
    return InkWell(
      onTap: () => setState(() => _selectedLanguage = language),
      child: Container(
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
                  Text(language, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
            if (selected) Text('Selected', style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }

  Future<void> _savePreferences() async {
    final nextLanguage = _selectedLanguage;
    final nextCountry = _countryController.text.trim();
    final nextCurrency = _currencyController.text.trim();

    _initialLanguage = nextLanguage;
    _initialCountry = nextCountry;
    _initialCurrency = nextCurrency;
    setState(() {});

    try {
      final accountBloc = context.read<AccountBloc>();
      final state = accountBloc.state;
      final basePrefs = state is AccountLoadedState
          ? state.preferences
          : await InjectionContainer.preferencesLocalDataSource
              .getPreferences();
      final updated = basePrefs.copyWith(
        language: nextLanguage,
        country: nextCountry.isNotEmpty ? nextCountry : basePrefs.country,
      );
      accountBloc.add(SavePreferencesEvent(updated));
    } catch (_) {
      try {
        final basePrefs = await InjectionContainer.preferencesLocalDataSource
            .getPreferences();
        final updated = basePrefs.copyWith(
          language: nextLanguage,
          country: nextCountry.isNotEmpty ? nextCountry : basePrefs.country,
        );
        await InjectionContainer.preferencesLocalDataSource
            .savePreferences(updated);
      } catch (_) {}
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Language & region preferences saved'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    TextInputAction textInputAction = TextInputAction.next,
    void Function(String)? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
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
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _hasChanges ? _savePreferences : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
            disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Save Preferences', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16, color: Colors.white)),
        ),
      ),
    );
  }
}
