import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class InstallmentsCalendarScreen extends StatefulWidget {
  const InstallmentsCalendarScreen({super.key});

  @override
  State<InstallmentsCalendarScreen> createState() => _InstallmentsCalendarScreenState();
}

class _InstallmentsCalendarScreenState extends State<InstallmentsCalendarScreen> {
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
        _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
      });
    }
  }

  void _nextMonth() {
    if (_selectedMonth.isBefore(_endMonth)) {
      setState(() {
        _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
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

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final daysInMonth = DateUtils.getDaysInMonth(_selectedMonth.year, _selectedMonth.month);
    final firstWeekday = DateTime(_selectedMonth.year, _selectedMonth.month, 1).weekday % 7;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: NesoColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Calendario de Cuotas',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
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
              final pendingAmountByDay = {};
              final paidAmountByDay = {};
              final statusByDayInMonth = {};
              final monthItems = [];

              for (final doc in allDocs) {
                final raw = doc.data();
                if (raw is! Map) continue;
                final data = Map.from(raw);
                final status = (data['status'] ?? 'pending').toString().toLowerCase();
                if (status == 'rescinded' || status == 'cancelled') continue;

                final rawTs = data['dueDate'];
                if (rawTs is Timestamp) {
                  final dt = rawTs.toDate();
                  final dueDay = DateTime(dt.year, dt.month, dt.day);
                  final amt = _toDouble(data['amount']);
                  final paidAmt = _toDouble(data['paidAmount']);
                  final isPaid = status == 'paid' || (amt > 0 && paidAmt >= amt - 0.009);
                  final isOverdue = !isPaid && dueDay.isBefore(today);

                  if (dt.year == _selectedMonth.year && dt.month == _selectedMonth.month) {
                    if (isPaid) {
                      paidAmountByDay[dt.day] = _toDouble(paidAmountByDay[dt.day]) + amt;
                      if (statusByDayInMonth[dt.day] != 'overdue' && statusByDayInMonth[dt.day] != 'pending') {
                        statusByDayInMonth[dt.day] = 'paid';
                      }
                    } else {
                      final rem = (amt - paidAmt).clamp(0.0, double.infinity);
                      pendingAmountByDay[dt.day] = _toDouble(pendingAmountByDay[dt.day]) + rem;
                      if (isOverdue) {
                        statusByDayInMonth[dt.day] = 'overdue';
                      } else if (statusByDayInMonth[dt.day] != 'overdue') {
                        statusByDayInMonth[dt.day] = 'pending';
                      }
                    }

                    final enriched = Map.from(data);
                    enriched['parsedDate'] = dt;
                    enriched['parsedAmount'] = amt;
                    enriched['isPaid'] = isPaid;
                    enriched['isOverdue'] = isOverdue;
                    monthItems.add(enriched);
                  }
                }
              }

              monthItems.sort((a, b) {
                final mapA = a as Map;
                final mapB = b as Map;
                final da = mapA['parsedDate'] as DateTime;
                final db = mapB['parsedDate'] as DateTime;
                return da.compareTo(db);
              });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                          onPressed: _selectedMonth.isAfter(_startMonth) ? _previousMonth : null,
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
                          onPressed: _selectedMonth.isBefore(_endMonth) ? _nextMonth : null,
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
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                        final dayStatus = statusByDayInMonth[dayNumber];
                        final pendAmt = _toDouble(pendingAmountByDay[dayNumber]);
                        final paidAmt = _toDouble(paidAmountByDay[dayNumber]);

                        Color accentColor = NesoColors.primary;
                        Color bgColor = isToday
                            ? NesoColors.primary.withValues(alpha: 0.12)
                            : NesoColors.surface;
                        String? badgeLabel;

                        if (dayStatus == 'overdue' && pendAmt > 0) {
                          accentColor = Colors.redAccent;
                          bgColor = Colors.redAccent.withValues(alpha: 0.18);
                          badgeLabel = '\$${pendAmt.toStringAsFixed(0)}';
                        } else if (dayStatus == 'pending' && pendAmt > 0) {
                          accentColor = NesoColors.primary;
                          bgColor = NesoColors.primary.withValues(alpha: 0.18);
                          badgeLabel = '\$${pendAmt.toStringAsFixed(0)}';
                        } else if (dayStatus == 'paid' && paidAmt > 0) {
                          accentColor = Colors.greenAccent;
                          bgColor = Colors.green.withValues(alpha: 0.18);
                          badgeLabel = '✓ \$${paidAmt.toStringAsFixed(0)}';
                        }

                        return Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: (dayStatus != null || isToday)
                                  ? accentColor
                                  : const Color(0xFF2A2A2A),
                              width: (dayStatus != null || isToday) ? 1.5 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$dayNumber',
                                style: TextStyle(
                                  color: (dayStatus != null || isToday)
                                      ? accentColor
                                      : Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              if (badgeLabel != null)
                                Text(
                                  badgeLabel,
                                  style: TextStyle(
                                    color: accentColor,
                                    fontSize: 9,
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
                  const SizedBox(height: 12),
                  const Text(
                    'Cuotas del mes',
                    style: TextStyle(color: NesoColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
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
                              border: Border.all(color: const Color(0xFF2A2A2A)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.event_available_rounded,
                                  color: NesoColors.primary.withValues(alpha: 0.6),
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
                              final data = monthItems[index] as Map;
                              final amt = _toDouble(data['parsedAmount']);
                              final isPaid = data['isPaid'] == true;
                              final isOverdue = data['isOverdue'] == true;

                              Color itemColor = NesoColors.primary;
                              String stateLabel = 'Pendiente';
                              if (isPaid) {
                                itemColor = Colors.greenAccent;
                                stateLabel = 'Pagada';
                              } else if (isOverdue) {
                                itemColor = Colors.redAccent;
                                stateLabel = 'Vencida';
                              }

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: NesoColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: itemColor.withValues(alpha: 0.45)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (data['title'] ?? 'Cuota de financiamiento').toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${data['dateFormatted'] ?? 'Vencimiento este mes'} • $stateLabel',
                                            style: TextStyle(
                                              color: itemColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '\$${amt.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        color: itemColor,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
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
