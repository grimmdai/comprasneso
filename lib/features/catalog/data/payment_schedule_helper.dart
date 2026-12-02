class InstallmentScheduleItem {
  final String label;
  final DateTime date;
  final double amount;
  final bool isToday;

  const InstallmentScheduleItem({
    required this.label,
    required this.date,
    required this.amount,
    this.isToday = false,
  });
}

class PaymentScheduleHelper {
  static String formatShortDate(DateTime date) {
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    final day = date.day.toString().padLeft(2, '0');
    final month = months[date.month - 1];
    return '$day $month ${date.year}';
  }

  static double unitAmount({
    required double totalPrice,
    required int installments,
  }) {
    if (totalPrice <= 0) return 0;
    if (installments <= 0) return totalPrice;
    return totalPrice / (installments + 1);
  }

  static List<InstallmentScheduleItem> buildSchedule({
    required double totalPrice,
    required int installments,
    required String frequency,
    DateTime? startDate,
  }) {
    if (totalPrice <= 0 || installments <= 0) return const [];

    final baseDate = startDate ?? DateTime.now();
    final today = DateTime(baseDate.year, baseDate.month, baseDate.day);
    final double cuotaDiaValor = unitAmount(
      totalPrice: totalPrice,
      installments: installments,
    );

    final normalizedFreq = frequency.toLowerCase().trim();
    final items = <InstallmentScheduleItem>[
      InstallmentScheduleItem(
        label: 'Inicial (Pagas hoy)',
        date: today,
        amount: cuotaDiaValor,
        isToday: true,
      ),
    ];

    for (int step = 1; step <= installments; step++) {
      final dueDate = _addInterval(
        start: today,
        step: step,
        frequency: normalizedFreq,
      );
      items.add(
        InstallmentScheduleItem(
          label: 'Cuota $step',
          date: dueDate,
          amount: cuotaDiaValor,
        ),
      );
    }

    return items;
  }

  static DateTime _addInterval({
    required DateTime start,
    required int step,
    required String frequency,
  }) {
    if (frequency.startsWith('sem')) {
      return start.add(Duration(days: 7 * step));
    }
    if (frequency.startsWith('quin')) {
      return start.add(Duration(days: 15 * step));
    }

    // Mensual: avanza `step` meses respetando el último día del mes si hace falta
    final targetMonthTotal = (start.year * 12) + (start.month - 1) + step;
    final targetYear = targetMonthTotal ~/ 12;
    final targetMonth = (targetMonthTotal % 12) + 1;
    final lastDayOfTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay =
        start.day > lastDayOfTargetMonth ? lastDayOfTargetMonth : start.day;

    return DateTime(targetYear, targetMonth, clampedDay);
  }
}
