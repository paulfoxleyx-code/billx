import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/client_address.dart';

/// Card showing "BILL TO" recipient information, address, and invoice date.
class BillToCard extends StatelessWidget {
  final ClientAddress client;

  const BillToCard({
    super.key,
    required this.client,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('d MMM yyyy').format(client.invoiceDate);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F7FF),
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // BILL TO label
          Text(
            'BILL TO',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),

          // Client / Party Name
          Text(
            client.clientName,
            style: AppTextStyles.storeTitle.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),

          // Address
          Text(
            client.address,
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),

          // Invoice date
          Text(
            'Invoice date: $formattedDate',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
