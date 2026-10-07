import 'package:equatable/equatable.dart';

/// Domain entity representing monthly sales metrics.
class SalesMetrics extends Equatable {
  final double currentMonthTotal;
  final double previousMonthTotal;
  final double growthPercentage;
  final String selectedMonth;
  final List<double> sparklineTrend;

  const SalesMetrics({
    required this.currentMonthTotal,
    required this.previousMonthTotal,
    required this.growthPercentage,
    required this.selectedMonth,
    required this.sparklineTrend,
  });

  String get previousMonth {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final index = months.indexWhere(
      (m) => m.toLowerCase() == selectedMonth.toLowerCase(),
    );
    if (index == -1) return 'Prev';
    return months[(index - 1 + 12) % 12];
  }

  String get fullMonthName {
    const monthMap = {
      'jan': 'January',
      'feb': 'February',
      'mar': 'March',
      'apr': 'April',
      'may': 'May',
      'jun': 'June',
      'jul': 'July',
      'aug': 'August',
      'sep': 'September',
      'oct': 'October',
      'nov': 'November',
      'dec': 'December',
    };
    return monthMap[selectedMonth.toLowerCase()] ?? selectedMonth;
  }

  String get previousMonthFullName {
    const monthMap = {
      'jan': 'December',
      'feb': 'January',
      'mar': 'February',
      'apr': 'March',
      'may': 'April',
      'jun': 'May',
      'jul': 'June',
      'aug': 'July',
      'sep': 'August',
      'oct': 'September',
      'nov': 'October',
      'dec': 'November',
    };
    return monthMap[selectedMonth.toLowerCase()] ?? previousMonth;
  }

  @override
  List<Object?> get props => [
        currentMonthTotal,
        previousMonthTotal,
        growthPercentage,
        selectedMonth,
        sparklineTrend,
      ];
}
