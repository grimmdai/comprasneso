import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/data/installment_lifecycle_service.dart';
import 'package:comprasneso/features/wallet/presentation/installment_payment_screen.dart';
import '../installments_calendar_screen.dart';

class PaymentDatesSliderWidget extends StatelessWidget {
  const PaymentDatesSliderWidget({super.key});

  List _generateNext30Days() {
    final daysList = [];
    final now = DateTime.now();

    const weekdays = ['DOM', 'LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB'];
    const months = [
      'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
      'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'
    ];

    for (var i = 0; i < 30; i++) {
      final date = now.add(Duration(days: i));
      final dayName = weekdays[date.weekday % 7];
      final monthName = months[date.month - 1];

      daysList.add({
        'dateObj': date,
        'dateLabel': '$dayName ${date.day} $monthName',
        'isToday': i == 0,
      });
    }
    return daysList;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final daysList = _generateNext30Days();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Calendario de cuotas',
              style: TextStyle(color: NesoColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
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
                style: TextStyle(color: NesoColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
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
            final amountByDay = {};
            final paidAmountByDay = {};
            final statusByDay = {};
            final pendingInstallments = [];
            bool hasDueOrOverdueToday = false;

            for (final doc in docs) {
              final raw = doc.data();
              if (raw is! Map) continue;
              final data = Map.from(raw);
              data['id'] = doc.id;

              final status = (data['status'] ?? 'pending').toString().toLowerCase();
              if (status == 'rescinded' || status == 'cancelled') continue;

              final amt = InstallmentLifecycleService.toDouble(data['amount']);
              final paidAmt = InstallmentLifecycleService.toDouble(data['paidAmount']);
              final isPaid = status == 'paid' || (amt > 0 && paidAmt >= amt - 0.009);
              final remainingAmt = isPaid ? 0.0 : (amt - paidAmt).clamp(0.0, double.infinity);

              final rawTs = data['dueDate'];
              if (rawTs is Timestamp) {
                final dt = rawTs.toDate();
                final dueDay = DateTime(dt.year, dt.month, dt.day);
                final key = '${dt.year}-${dt.month}-${dt.day}';

                if (isPaid) {
                  paidAmountByDay[key] = (paidAmountByDay[key] ?? 0.0) + amt;
                  if (statusByDay[key] != 'overdue' && statusByDay[key] != 'pending') {
                    statusByDay[key] = 'paid';
                  }
                } else if (remainingAmt > 0) {
                  amountByDay[key] = (amountByDay[key] ?? 0.0) + remainingAmt;
                  final itemCopy = Map.from(data);
                  itemCopy['remainingAmount'] = remainingAmt;
                  pendingInstallments.add(itemCopy);

                  if (dueDay.isBefore(today)) {
                    statusByDay[key] = 'overdue';
                    hasDueOrOverdueToday = true;
                  } else {
                    if (statusByDay[key] != 'overdue') {
                      statusByDay[key] = 'pending';
                    }
                    if (dueDay.isAtSameMomentAs(today)) {
                      hasDueOrOverdueToday = true;
                    }
                  }
                }
              }
            }

            final hasPendingInstallments = pendingInstallments.isNotEmpty;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 60,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: daysList.length,
                    itemBuilder: (context, index) {
                      final dayInfo = daysList[index] as Map;
                      final dateObj = dayInfo['dateObj'] as DateTime;
                      final isToday = dayInfo['isToday'] == true;
                      final dayKey = '${dateObj.year}-${dateObj.month}-${dateObj.day}';
                      final dayStatus = statusByDay[dayKey];
                      final pendingAmt = InstallmentLifecycleService.toDouble(amountByDay[dayKey]);
                      final paidAmt = InstallmentLifecycleService.toDouble(paidAmountByDay[dayKey]);

                      Color accentColor = NesoColors.primary;
                      Color bgColor = isToday
                          ? NesoColors.primary.withValues(alpha: 0.10)
                          : NesoColors.surface;
                      String labelText = 'Sin cuota';

                      if (dayStatus == 'overdue' && pendingAmt > 0) {
                        accentColor = Colors.redAccent;
                        bgColor = Colors.redAccent.withValues(alpha: 0.16);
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
                        width: 88,
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: (dayStatus != null || isToday)
                                ? accentColor
                                : const Color(0xFF2A2A2A),
                            width: (dayStatus != null || isToday) ? 1.3 : 1.0,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isToday ? 'HOY ${dateObj.day}' : '${dayInfo['dateLabel']}',
                              style: TextStyle(
                                color: isToday ? accentColor : NesoColors.textMuted,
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
                                fontSize: 11,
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
                if (!hasPendingInstallments)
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
                else ...[
                  if (hasDueOrOverdueToday)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.orangeAccent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.5)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.notifications_active_rounded, color: Colors.orangeAccent, size: 15),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Tienes cuota activa por vencer o vencer hoy (7 días de prórroga antes de rescisión).',
                              style: TextStyle(color: Colors.orangeAccent, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(
                    height: 38,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NesoColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.payments_rounded, size: 18),
                      label: const Text(
                        'Pagar cuota',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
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
              ],
            );
          },
        ),
      ],
    );
  }
}
