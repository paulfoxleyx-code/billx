import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/sales_metrics.dart';
import 'custom_sparkline_painter.dart';

/// Hero gradient card displaying monthly total sales, percentage growth, and trend sparkline.
class TotalSalesCard extends StatelessWidget {
  final SalesMetrics metrics;
  final ValueChanged<String>? onMonthChanged;
  final VoidCallback? onTap;

  const TotalSalesCard({
    super.key,
    required this.metrics,
    this.onMonthChanged,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusExtraLarge,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: AppColors.salesCardGradient,
          borderRadius: AppDimensions.borderRadiusExtraLarge,
          boxShadow: const [
            BoxShadow(
              color: Color(0x280D53FC),
              offset: Offset(0, 10),
              blurRadius: 24,
              spreadRadius: 0,
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 22.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Title + Month Dropdown Pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Total sales this month',
                    style: AppTextStyles.cardHeaderWhite,
                  ),
                ),
                const SizedBox(width: 8),
                _buildMonthDropdown(context),
              ],
            ),
            const SizedBox(height: 14),

            // Main Hero Metric
            Text(
              CurrencyFormatter.format(metrics.currentMonthTotal),
              style: AppTextStyles.salesHeroAmount,
            ),
            const SizedBox(height: 18),

            // Bottom Row: Growth Info + Sparkline Trend Chart
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            metrics.growthPercentage >= 0
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${metrics.growthPercentage.abs()}% vs last month',
                              style: AppTextStyles.metricGrowthText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${metrics.previousMonth}: ${CurrencyFormatter.format(metrics.previousMonthTotal)}',
                        style: AppTextStyles.metricSubtext,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Sparkline graph
                SizedBox(
                  width: 105,
                  height: 40,
                  child: CustomPaint(
                    painter: CustomSparklinePainter(
                      points: metrics.sparklineTrend,
                      lineColor: Colors.white,
                      strokeWidth: 2.8,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthDropdown(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (month) => onMonthChanged?.call(month),
      offset: const Offset(0, 36),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      itemBuilder: (context) => ['Sep', 'Aug', 'Jul', 'Jun']
          .map(
            (m) => PopupMenuItem(
              value: m,
              child: Text(
                m,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(metrics.selectedMonth, style: AppTextStyles.monthDropdownText),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
