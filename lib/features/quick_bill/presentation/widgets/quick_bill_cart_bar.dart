import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_state.dart';
import '../pages/quick_counter_bill_page.dart';

/// Floating sticky Cart Bar for BillX quick billing.
/// Displays active item count, live subtotal, and one-tap checkout navigation.
class QuickBillCartBar extends StatelessWidget {
  final VoidCallback? onTap;

  const QuickBillCartBar({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuickBillBloc, QuickBillState>(
      builder: (context, state) {
        if (state is! QuickBillLoadedState) {
          return const SizedBox.shrink();
        }

        final count = state.draft.products
            .where((p) => p.effectiveQuantityMilli > 0)
            .fold<int>(0, (sum, p) => sum + p.quantity);
        if (count == 0) {
          return const SizedBox.shrink();
        }

        final total = state.draft.subtotal;

        return SafeArea(
          top: false,
          child: ResponsiveScaler.centeredContainer(
            context: context,
            maxWidth: 640,
            child: Container(
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              elevation: 8,
              shadowColor: AppColors.primaryBlue.withValues(alpha: 0.35),
              child: InkWell(
                onTap: onTap ??
                    () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const QuickCounterBillPage(showBackButton: true),
                        ),
                      );
                    },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      // Cart Badge Tag
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'CART',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Item Count
                      Text(
                        '$count ${count == 1 ? 'ITEM' : 'ITEMS'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      // Total Amount
                      Text(
                        '₹${total.toStringAsFixed(total.truncateToDouble() == total ? 0 : 2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'View Bill',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }
}

// Backwards-compatible alias if needed
typedef QuickCartBar = QuickBillCartBar;
