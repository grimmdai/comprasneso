import 'package:cloud_firestore/cloud_firestore.dart';

enum SemaphoreStatus {
  overdue,
  dueSoon,
  onTrack,
}

class ClientInstallmentSemaphoreItem {
  final String userId;
  final String clientName;
  final String clientEmail;
  final String clientPhone;
  final SemaphoreStatus status;
  final int overdueCount;
  final int dueSoonCount;
  final int pendingCount;
  final double pendingAmountUSD;
  final double overdueAmountUSD;
  final DateTime? nextDueDate;
  final String nextInstallmentTitle;

  const ClientInstallmentSemaphoreItem({
    required this.userId,
    required this.clientName,
    required this.clientEmail,
    required this.clientPhone,
    required this.status,
    required this.overdueCount,
    required this.dueSoonCount,
    required this.pendingCount,
    required this.pendingAmountUSD,
    required this.overdueAmountUSD,
    required this.nextDueDate,
    required this.nextInstallmentTitle,
  });
}

class AdminInstallmentSemaphoreService {
  final FirebaseFirestore _firestore;
  final int dueSoonThresholdDays;

  AdminInstallmentSemaphoreService({
    FirebaseFirestore? firestore,
    this.dueSoonThresholdDays = 3,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  bool _isClosedStatus(String rawStatus) {
    final s = rawStatus.trim().toLowerCase();
    return s == 'paid' ||
        s == 'pagada' ||
        s == 'rescinded' ||
        s == 'cancelled' ||
        s == 'canceled';
  }

  double _toDouble(dynamic val) {
    if (val is num) return val.toDouble();
    if (val == null) return 0.0;
    final cleaned = val.toString().replaceAll(',', '.').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  String _resolveClientName(Map<String, dynamic> userData, String fallbackId) {
    final first = (userData['firstName'] ?? '').toString().trim();
    final last = (userData['firstLastName'] ?? '').toString().trim();
    final full = '$first $last'.trim();
    if (full.isNotEmpty) return full;

    final displayName = (userData['displayName'] ?? userData['name'] ?? '')
        .toString()
        .trim();
    if (displayName.isNotEmpty) return displayName;

    final email = (userData['email'] ?? '').toString().trim();
    if (email.contains('@')) return email.split('@').first;

    return 'Cliente $fallbackId';
  }

  String _resolvePhone(Map<String, dynamic> userData) {
    for (final key in ['whatsapp', 'phoneNumber', 'phone', 'telefono']) {
      final raw = (userData[key] ?? '').toString().trim();
      if (raw.isNotEmpty) return raw;
    }
    return '';
  }

  Stream<List<ClientInstallmentSemaphoreItem>> watchClientSemaphore() {
    return _firestore.collection('users').snapshots().asyncMap((usersSnap) async {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      final futures = usersSnap.docs.map((userDoc) async {
        final userData = userDoc.data();
        final userId = userDoc.id;

        final instSnap = await _firestore
            .collection('users')
            .doc(userId)
            .collection('installments')
            .get();

        if (instSnap.docs.isEmpty) {
          return null;
        }

        int overdueCount = 0;
        int dueSoonCount = 0;
        int pendingCount = 0;
        double pendingAmountUSD = 0.0;
        double overdueAmountUSD = 0.0;

        DateTime? earliestDueDate;
        String earliestTitle = '';

        for (final doc in instSnap.docs) {
          final data = doc.data();
          final rawStatus = (data['status'] ?? 'pending').toString();
          if (_isClosedStatus(rawStatus)) continue;

          final amount = _toDouble(data['amount']);
          final paidAmount = _toDouble(data['paidAmount']);
          final remaining = (amount - paidAmount).clamp(0.0, double.infinity);
          if (remaining <= 0.009) continue;

          pendingCount++;
          pendingAmountUSD += remaining;

          final ts = data['dueDate'];
          DateTime? dueDate;
          if (ts is Timestamp) {
            dueDate = ts.toDate();
          } else if (ts is DateTime) {
            dueDate = ts;
          }

          final title = (data['title'] ?? 'Cuota pendiente').toString().trim();

          if (dueDate != null) {
            final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
            final diffDays = dueDay.difference(todayStart).inDays;

            if (diffDays < 0) {
              overdueCount++;
              overdueAmountUSD += remaining;
            } else if (diffDays <= dueSoonThresholdDays) {
              dueSoonCount++;
            }

            if (earliestDueDate == null || dueDate.isBefore(earliestDueDate)) {
              earliestDueDate = dueDate;
              earliestTitle = title;
            }
          }
        }

        if (pendingCount == 0) {
          return null;
        }

        final SemaphoreStatus status;
        if (overdueCount > 0) {
          status = SemaphoreStatus.overdue;
        } else if (dueSoonCount > 0) {
          status = SemaphoreStatus.dueSoon;
        } else {
          status = SemaphoreStatus.onTrack;
        }

        return ClientInstallmentSemaphoreItem(
          userId: userId,
          clientName: _resolveClientName(userData, userId),
          clientEmail: (userData['email'] ?? '').toString().trim(),
          clientPhone: _resolvePhone(userData),
          status: status,
          overdueCount: overdueCount,
          dueSoonCount: dueSoonCount,
          pendingCount: pendingCount,
          pendingAmountUSD: double.parse(pendingAmountUSD.toStringAsFixed(2)),
          overdueAmountUSD: double.parse(overdueAmountUSD.toStringAsFixed(2)),
          nextDueDate: earliestDueDate,
          nextInstallmentTitle: earliestTitle,
        );
      });

      final resolved = await Future.wait(futures);
      final items = resolved.whereType<ClientInstallmentSemaphoreItem>().toList();

      items.sort((a, b) {
        final rankA = _statusPriority(a.status);
        final rankB = _statusPriority(b.status);
        if (rankA != rankB) return rankA.compareTo(rankB);

        final dateA = a.nextDueDate ?? DateTime(2100);
        final dateB = b.nextDueDate ?? DateTime(2100);
        return dateA.compareTo(dateB);
      });

      return items;
    });
  }

  int _statusPriority(SemaphoreStatus status) {
    switch (status) {
      case SemaphoreStatus.overdue:
        return 0;
      case SemaphoreStatus.dueSoon:
        return 1;
      case SemaphoreStatus.onTrack:
        return 2;
    }
  }
}
