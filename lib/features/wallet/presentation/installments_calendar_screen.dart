import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/data/installment_lifecycle_service.dart';
import 'package:comprasneso/features/wallet/data/installment_semaphore_logic.dart';
import 'widgets/calendar_day_cell.dart';
import 'widgets/calendar_month_item_card.dart';

class InstallmentsCalendarScreen extends StatefulWidget {
  const InstallmentsCalendarScreen({super.key});

  @override
  State<InstallmentsCalendarScreen> createState() =>
      _InstallmentsCalendarScreenState();
}

class _InstallmentsCalendarScreenState
    extends State<InstallmentsCalendarScreen> {
  late DateTime _selectedMonth;
  late DateTime _startMonth;
  late DateTime _endMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startMonth = DateTime(now.year, now.month, 1);
    _selectedMonth = _startMonth;
    _endMonth = DateTime(now.year + 3, now.month, 1);
  }

  void _previousMonth() {
    if (_selectedMonth.isAfter(_startMonth)) {
      setState(() {
        _selectedMonth =
            DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
      });
    }
  }

  void _nextMonth() {
    if (_selectedMonth.isBefore(_endMonth)) {
      setState(() {
        _selectedMonth =
            DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
      });
    }
  }

  String _getMonthName(int month) {
    const months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final daysInMonth =
        DateUtils.getDaysInMonth(_selectedMonth.year, _selectedMonth.month);
    final firstWeekday =
        DateTime(_selectedMonth.year, _selectedMonth.month, 1).weekday % 7;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: NesoColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Calendario de Cuotas',
          style: TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: StreamBuilder<QuerySnapshot>(
            stream: currentUser != null
                ? FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUser.uid)
                    .collection('installments')
                    .snapshots()
                : const Stream.empty(),
            builder: (context, snapshot) {
              final allDocs = snapshot.hasData ? snapshot.data!.docs : const [];
              final eval =
                  InstallmentSemaphoreLogic.evaluateInstallments(allDocs, today);
              final pendingAmountByDay = eval['pendingAmountByDay'] as Map;
              final paidAmountByDay = eval['paidAmountByDay'] as Map;
              final statusByDay = eval['statusByDay'] as Map;
              final allParsed = eval['monthItems'] as List;

              final monthItems = allParsed.where((rawItem) {
                final m = rawItem as Map;
                final dt = m['parsedDate'] as DateTime;
                return dt.year == _selectedMonth.year &&
                    dt.month == _selectedMonth.month;
              }).toList();

              monthItems.sort((a, b) {
                final da = (a as Map)['parsedDate'] as DateTime;
                final db = (b as Map)['parsedDate'] as DateTime;
                return da.compareTo(db);
              });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: NesoColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF2A2A2A)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.chevron_left_rounded,
                            color: _selectedMonth.isAfter(_startMonth)
                                ? NesoColors.primary
                                : Colors.grey.shade700,
                            size: 26,
                          ),
                          onPressed: _selectedMonth.isAfter(_startMonth)
                              ? _previousMonth
                              : null,
                        ),
                        Text(
                          '${_getMonthName(_selectedMonth.month)} ${_selectedMonth.year}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.chevron_right_rounded,
                            color: _selectedMonth.isBefore(_endMonth)
                                ? NesoColors.primary
                                : Colors.grey.shade700,
                            size: 26,
                          ),
                          onPressed: _selectedMonth.isBefore(_endMonth)
                              ? _nextMonth
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const ['DOM', 'LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB']
                        .map(
                          (day) => Expanded(
                            child: Center(
                              child: Text(
                                day,
                                style: const TextStyle(
                                  color: NesoColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    flex: 5,
                    child: GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: firstWeekday + daysInMonth,
                      itemBuilder: (context, index) {
                        if (index < firstWeekday) {
                          return const SizedBox.shrink();
                        }

                        final dayNumber = index - firstWeekday + 1;
                        final isToday = now.year == _selectedMonth.year &&
                            now.month == _selectedMonth.month &&
                            now.day == dayNumber;
                        final dayDate = DateTime(
                            _selectedMonth.year, _selectedMonth.month, dayNumber);
                        final key = InstallmentSemaphoreLogic.dayKey(dayDate);

                        return CalendarDayCell(
                          dayNumber: dayNumber,
                          isToday: isToday,
                          dayStatus: statusByDay[key] as String?,
                          pendAmt: InstallmentLifecycleService.toDouble(
                              pendingAmountByDay[key]),
                          paidAmt: InstallmentLifecycleService.toDouble(
                              paidAmountByDay[key]),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Cuotas del mes',
                    style: TextStyle(
                        color: NesoColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    flex: 4,
                    child: monthItems.isEmpty
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: NesoColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: const Color(0xFF2A2A2A)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.event_available_rounded,
                                  color:
                                      NesoColors.primary.withValues(alpha: 0.6),
                                  size: 36,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No posee cuotas para ${_getMonthName(_selectedMonth.month)} ${_selectedMonth.year}',
                                  style: const TextStyle(
                                    color: NesoColors.textMuted,
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: monthItems.length,
                            itemBuilder: (context, index) {
                              final item = monthItems[index] as Map;
                              return CalendarMonthItemCard(
                                itemData: item,
                                amount: InstallmentLifecycleService.toDouble(
                                    item['parsedAmount']),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
