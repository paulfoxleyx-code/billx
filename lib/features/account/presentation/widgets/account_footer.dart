import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/app_info_service.dart';

/// Branding footer showing "SM BillX" and dynamic "A product of Salesmarker.in · v{version}".
class AccountFooter extends StatefulWidget {
  const AccountFooter({super.key});

  @override
  State<AccountFooter> createState() => _AccountFooterState();
}

class _AccountFooterState extends State<AccountFooter> {
  String _version = AppInfoService.instance.version;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final v = await AppInfoService.instance.getAppVersion();
    if (mounted && v != _version) {
      setState(() => _version = v);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'SM BillX',
          style: AppTextStyles.storeTitle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: AppColors.primaryBlue,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'A product of Salesmarker.in · v$_version',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
