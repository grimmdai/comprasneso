import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/data/installment_lifecycle_service.dart';
import 'package:comprasneso/features/wallet/data/installment_semaphore_logic.dart';
import 'package:comprasneso/features/wallet/presentation/installment_payment_screen.dart';
import '../installments_calendar_screen.dart';

class PaymentDatesSliderWidget extends StatelessWidget {
  const PaymentDatesSliderWidget({super.key});

  List _generateNext30Days(DateTime today) {
    final daysList = [];
    const weekdays = ['DOM', 'LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB'];
    const months = [
      'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
      'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'
    ];

    for (var i = 0; i < 30; i++) {
      final date = today.add(Duration(days: i));
      daysList.add({
        'dateObj': date,
        'dateLabel':
            '${weekdays[date.weekday % 7]} ${date.day} ${months[date.month - 1]}',
        'isToday': i == 0,
      });
    }
    return daysList;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysList = _generateNext30Days(today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Calendario de cuotas',
              style: TextStyle(
                  color: NesoColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(50, 24),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const InstallmentsCalendarScreen(),
                  ),
                );
              },
              child: const Text(
                'Ver todo',
                style: TextStyle(
                    color: NesoColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        StreamBuilder<QuerySnapshot>(
          stream: currentUser != null
              ? FirebaseFirestore.instance
                  .collection('users')
                  .doc(currentUser.uid)
                  .collection('installments')
                  .snapshots()
              : const Stream.empty(),
          builder: (context, snapshot) {
            final docs = snapshot.hasData ? snapshot.data!.docs : const [];
            final eval = InstallmentSemaphoreLogic.evaluateInstallments(docs, today);
            final pendingAmountByDay = eval['pendingAmountByDay'] as Map;
            final paidAmountByDay = eval['paidAmountByDay'] as Map;
            final statusByDay = eval['statusByDay'] as Map;
            final pendingInstallments = eval['pendingInstallments'] as List;

            final paidToday = eval['paidToday'] == true;
            final paidTodayAmount =
                InstallmentLifecycleService.toDouble(eval['paidTodayAmount']);
            final minOverdueDaysAgo = eval['minOverdueDaysAgo'] as int?;
            final overdueDate = eval['overdueDate'] as DateTime?;
            final hasDueToday = eval['hasDueToday'] == true;
            final todayDueDate = eval['todayDueDate'] as DateTime?;
            final minDaysUntilDueSoon = eval['minDaysUntilDueSoon'] as int?;
            final dueSoonDate = eval['dueSoonDate'] as DateTime?;

            final hasAlert = minOverdueDaysAgo != null ||
                hasDueToday ||
                minDaysUntilDueSoon != null ||
                paidToday;

            final alertColor = minOverdueDaysAgo != null
                ? Colors.redAccent
                : (paidToday && !hasDueToday && minDaysUntilDueSoon == null
                    ? Colors.greenAccent
                    : Colors.amberAccent);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 62,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: daysList.length,
                    itemBuilder: (context, index) {
                      final dayInfo = daysList[index] as Map;
                      final dateObj = dayInfo['dateObj'] as DateTime;
                      final isToday = dayInfo['isToday'] == true;
                      final key = InstallmentSemaphoreLogic.dayKey(dateObj);
                      final dayStatus = statusByDay[key];
                      final pendingAmt =
                          InstallmentLifecycleService.toDouble(pendingAmountByDay[key]);
                      final paidAmt =
                          InstallmentLifecycleService.toDouble(paidAmountByDay[key]);

                      Color accentColor = NesoColors.primary;
                      Color bgColor = isToday
                          ? NesoColors.primary.withValues(alpha: 0.10)
                          : NesoColors.surface;
                      String labelText = 'Sin cuota';

                      if (dayStatus == 'overdue' && pendingAmt > 0) {
                        accentColor = Colors.redAccent;
                        bgColor = Colors.redAccent.withValues(alpha: 0.18);
                        labelText = 'Venc. \$${pendingAmt.toStringAsFixed(2)}';
                      } else if (dayStatus == 'due_today' && pendingAmt > 0) {
                        accentColor = Colors.amberAccent;
                        bgColor = Colors.amberAccent.withValues(alpha: 0.18);
                        labelText = 'Hoy \$${pendingAmt.toStringAsFixed(2)}';
                      } else if (dayStatus == 'due_soon' && pendingAmt > 0) {
                        accentColor = Colors.amberAccent;
                        bgColor = Colors.amberAccent.withValues(alpha: 0.18);
                        labelText = '\$${pendingAmt.toStringAsFixed(2)}';
                      } else if (dayStatus == 'pending' && pendingAmt > 0) {
                        accentColor = NesoColors.primary;
                        bgColor = NesoColors.primary.withValues(alpha: 0.16);
                        labelText = '\$${pendingAmt.toStringAsFixed(2)}';
                      } else if (dayStatus == 'paid' && paidAmt > 0) {
                        accentColor = Colors.greenAccent;
                        bgColor = Colors.green.withValues(alpha: 0.18);
                        labelText = 'Pagada \$${paidAmt.toStringAsFixed(0)}';
                      }

                      return Container(
                        width: 92,
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: (dayStatus != null || isToday)
                                ? accentColor
                                : const Color(0xFF2A2A2A),
                            width: (dayStatus != null || isToday) ? 1.4 : 1.0,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isToday
                                  ? 'HOY ${dateObj.day}'
                                  : '${dayInfo['dateLabel']}',
                              style: TextStyle(
                                color: isToday
                                    ? accentColor
                                    : NesoColors.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              labelText,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                if (hasAlert)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: alertColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: alertColor.withValues(alpha: 0.55)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          minOverdueDaysAgo != null
                              ? Icons.error_outline_rounded
                              : (paidToday &&
                                      !hasDueToday &&
                                      minDaysUntilDueSoon == null
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.schedule_rounded),
                          color: alertColor,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            InstallmentSemaphoreLogic.buildClearNarrative(
                              paidToday: paidToday,
                              paidTodayAmount: paidTodayAmount,
                              minOverdueDaysAgo: minOverdueDaysAgo,
                              overdueDate: overdueDate,
                              hasDueToday: hasDueToday,
                              todayDueDate: todayDueDate,
                              minDaysUntilDueSoon: minDaysUntilDueSoon,
                              dueSoonDate: dueSoonDate,
                            ),
                            style: TextStyle(
                              color: alertColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (pendingInstallments.isEmpty)
                  const Center(
                    child: Text(
                      'No posee cuotas pendientes',
                      style: TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 38,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NesoColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.payments_rounded, size: 18),
                      label: const Text(
                        'Pagar cuota',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InstallmentPaymentScreen(
                              pendingInstallments: pendingInstallments,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
