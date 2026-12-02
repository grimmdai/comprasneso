import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/features/wallet/data/installment_lifecycle_service.dart';

class InstallmentSemaphoreLogic {
  static bool isClosedStatus(String rawStatus) {
    final s = rawStatus.toLowerCase().trim();
    return s == 'rescinded' || s == 'cancelled' || s == 'canceled';
  }

  static bool isPaidInstallment(String rawStatus, double amt, double paidAmt) {
    final s = rawStatus.toLowerCase().trim();
    return s == 'paid' || s == 'pagada' || (amt > 0 && paidAmt >= amt - 0.009);
  }

  static String dayKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  static String formatShortDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m';
  }

  static String formatFullDateLabel(DateTime dt, DateTime today) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final base = '$d/$m/${dt.year}';
    final diff = DateTime(dt.year, dt.month, dt.day).difference(today).inDays;
    if (diff == 0) return 'Vence hoy ($base)';
    if (diff == 1) return 'Vence mañana ($base)';
    if (diff > 1) return 'Vence en $diff días ($base)';
    if (diff == -1) return 'Venció ayer ($base)';
    return 'Venció hace ${diff.abs()} días ($base)';
  }

  static String buildClearNarrative({
    required bool paidToday,
    required double paidTodayAmount,
    required int? minOverdueDaysAgo,
    required DateTime? overdueDate,
    required bool hasDueToday,
    required DateTime? todayDueDate,
    required int? minDaysUntilDueSoon,
    required DateTime? dueSoonDate,
  }) {
    if (minOverdueDaysAgo != null && minOverdueDaysAgo > 0) {
      final dateTxt =
          overdueDate != null ? ' (${formatShortDate(overdueDate)})' : '';
      if (minOverdueDaysAgo == 1) {
        return 'Tienes una cuota vencida que venció ayer$dateTxt.';
      }
      return 'Tienes una cuota vencida$dateTxt (venció hace $minOverdueDaysAgo días).';
    }

    if (hasDueToday) {
      final dateTxt =
          todayDueDate != null ? ' (${formatShortDate(todayDueDate)})' : '';
      return 'Tienes una cuota que vence hoy$dateTxt.';
    }

    if (minDaysUntilDueSoon != null &&
        minDaysUntilDueSoon >= 1 &&
        minDaysUntilDueSoon <= 3) {
      final dateTxt =
          dueSoonDate != null ? ' (${formatShortDate(dueSoonDate)})' : '';
      if (minDaysUntilDueSoon == 1) {
        return 'Tienes una cuota que vence mañana$dateTxt.';
      }
      return 'Tienes una cuota que vence en $minDaysUntilDueSoon días$dateTxt.';
    }

    if (paidToday && paidTodayAmount > 0) {
      return 'Cuota de hoy pagada por \$${paidTodayAmount.toStringAsFixed(2)}.';
    }

    return 'Tienes cuotas pendientes programadas.';
  }

  static Map evaluateInstallments(List docs, DateTime today) {
    final pendingAmountByDay = {};
    final paidAmountByDay = {};
    final statusByDay = {};
    final pendingInstallments = [];
    final monthItems = [];

    bool paidToday = false;
    double paidTodayAmount = 0.0;
    int? minOverdueDaysAgo;
    DateTime? overdueDate;
    bool hasDueToday = false;
    DateTime? todayDueDate;
    int? minDaysUntilDueSoon;
    DateTime? dueSoonDate;

    for (final doc in docs) {
      final raw = doc.data();
      if (raw is! Map) continue;
      final data = Map.from(raw);
      data['id'] = doc.id;

      final status = (data['status'] ?? 'pending').toString();
      if (isClosedStatus(status)) continue;

      final amt = InstallmentLifecycleService.toDouble(data['amount']);
      final paidAmt = InstallmentLifecycleService.toDouble(data['paidAmount']);
      final isPaid = isPaidInstallment(status, amt, paidAmt);
      final remainingAmt =
          isPaid ? 0.0 : (amt - paidAmt).clamp(0.0, double.infinity);

      final rawTs = data['dueDate'];
      if (rawTs is! Timestamp) continue;

      final dt = rawTs.toDate();
      final dueDay = DateTime(dt.year, dt.month, dt.day);
      final key = dayKey(dueDay);
      final diffDays = dueDay.difference(today).inDays;
      final isOverdue = !isPaid && diffDays < 0;
      final isDueSoon = !isPaid && diffDays >= 0 && diffDays <= 3;

      if (isPaid) {
        final effectivePaid = paidAmt > 0 ? paidAmt : amt;
        paidAmountByDay[key] =
            InstallmentLifecycleService.toDouble(paidAmountByDay[key]) +
                effectivePaid;
        if (dueDay.isAtSameMomentAs(today)) {
          paidToday = true;
          paidTodayAmount += effectivePaid;
        }
        statusByDay[key] ??= 'paid';
      } else if (remainingAmt > 0) {
        pendingAmountByDay[key] =
            InstallmentLifecycleService.toDouble(pendingAmountByDay[key]) +
                remainingAmt;
        final itemCopy = Map.from(data);
        itemCopy['remainingAmount'] = remainingAmt;
        pendingInstallments.add(itemCopy);

        if (diffDays < 0) {
          statusByDay[key] = 'overdue';
          final daysAgo = diffDays.abs();
          if (minOverdueDaysAgo == null || daysAgo < minOverdueDaysAgo) {
            minOverdueDaysAgo = daysAgo;
            overdueDate = dueDay;
          }
        } else if (diffDays == 0) {
          if (statusByDay[key] != 'overdue') statusByDay[key] = 'due_today';
          hasDueToday = true;
          todayDueDate = dueDay;
        } else if (diffDays <= 3) {
          if (statusByDay[key] != 'overdue' &&
              statusByDay[key] != 'due_today') {
            statusByDay[key] = 'due_soon';
          }
          if (minDaysUntilDueSoon == null || diffDays < minDaysUntilDueSoon) {
            minDaysUntilDueSoon = diffDays;
            dueSoonDate = dueDay;
          }
        } else {
          statusByDay[key] ??= 'pending';
        }
      }

      final enriched = Map.from(data);
      enriched['parsedDate'] = dt;
      enriched['parsedAmount'] = amt;
      enriched['isPaid'] = isPaid;
      enriched['isOverdue'] = isOverdue;
      enriched['isDueSoon'] = isDueSoon;
      enriched['clearDateText'] = isPaid
          ? 'Pagada (${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year})'
          : formatFullDateLabel(dt, today);
      monthItems.add(enriched);
    }

    return {
      'pendingAmountByDay': pendingAmountByDay,
      'paidAmountByDay': paidAmountByDay,
      'statusByDay': statusByDay,
      'pendingInstallments': pendingInstallments,
      'monthItems': monthItems,
      'paidToday': paidToday,
      'paidTodayAmount': paidTodayAmount,
      'minOverdueDaysAgo': minOverdueDaysAgo,
      'overdueDate': overdueDate,
      'hasDueToday': hasDueToday,
      'todayDueDate': todayDueDate,
      'minDaysUntilDueSoon': minDaysUntilDueSoon,
      'dueSoonDate': dueSoonDate,
    };
  }
}
