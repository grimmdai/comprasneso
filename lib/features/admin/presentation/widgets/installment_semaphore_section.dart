import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_installment_semaphore_service.dart';

enum _SemaphoreFilter {
  all,
  overdue,
  dueSoon,
  onTrack,
}

class InstallmentSemaphoreSection extends StatefulWidget {
  final AdminInstallmentSemaphoreService? semaphoreService;

  const InstallmentSemaphoreSection({
    super.key,
    this.semaphoreService,
  });

  @override
  State<InstallmentSemaphoreSection> createState() =>
      _InstallmentSemaphoreSectionState();
}

class _InstallmentSemaphoreSectionState
    extends State<InstallmentSemaphoreSection> {
  late final AdminInstallmentSemaphoreService _service;
  _SemaphoreFilter _selectedFilter = _SemaphoreFilter.all;

  @override
  void initState() {
    super.initState();
    _service = widget.semaphoreService ?? AdminInstallmentSemaphoreService();
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Sin fecha';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}';
  }

  Color _statusColor(SemaphoreStatus status) {
    switch (status) {
      case SemaphoreStatus.overdue:
        return Colors.redAccent;
      case SemaphoreStatus.dueSoon:
        return Colors.amberAccent;
      case SemaphoreStatus.onTrack:
        return Colors.greenAccent;
    }
  }

  String _statusLabel(SemaphoreStatus status) {
    switch (status) {
      case SemaphoreStatus.overdue:
        return 'VENCIDO';
      case SemaphoreStatus.dueSoon:
        return 'POR VENCER';
      case SemaphoreStatus.onTrack:
        return 'AL DÍA';
    }
  }

  bool _matchesFilter(ClientInstallmentSemaphoreItem item) {
    switch (_selectedFilter) {
      case _SemaphoreFilter.all:
        return true;
      case _SemaphoreFilter.overdue:
        return item.status == SemaphoreStatus.overdue;
      case _SemaphoreFilter.dueSoon:
        return item.status == SemaphoreStatus.dueSoon;
      case _SemaphoreFilter.onTrack:
        return item.status == SemaphoreStatus.onTrack;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Semáforo de cuotas',
          style: TextStyle(
            color: NesoColors.primary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<ClientInstallmentSemaphoreItem>>(
          stream: _service.watchClientSemaphore(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: CircularProgressIndicator(
                    color: NesoColors.primary,
                    strokeWidth: 2.2,
                  ),
                ),
              );
            }

            if (snapshot.hasError) {
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  'No se pudo cargar el semáforo: ${snapshot.error}',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              );
            }

            final allItems = snapshot.data ?? const [];
            final overdueCount = allItems
                .where((e) => e.status == SemaphoreStatus.overdue)
                .length;
            final dueSoonCount = allItems
                .where((e) => e.status == SemaphoreStatus.dueSoon)
                .length;
            final onTrackCount = allItems
                .where((e) => e.status == SemaphoreStatus.onTrack)
                .length;

            final filtered = allItems.where(_matchesFilter).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryChip(
                        filter: _SemaphoreFilter.overdue,
                        label: 'Vencidos',
                        count: overdueCount,
                        color: Colors.redAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryChip(
                        filter: _SemaphoreFilter.dueSoon,
                        label: 'Por vencer',
                        count: dueSoonCount,
                        color: Colors.amberAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryChip(
                        filter: _SemaphoreFilter.onTrack,
                        label: 'Al día',
                        count: onTrackCount,
                        color: Colors.greenAccent,
                      ),
                    ),
                  ],
                ),
                if (_selectedFilter != _SemaphoreFilter.all) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() => _selectedFilter = _SemaphoreFilter.all);
                      },
                      child: const Text(
                        'Mostrar todos',
                        style: TextStyle(
                          color: NesoColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                if (filtered.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: NesoColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF2A2A2A)),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'No hay clientes en este estado',
                      style: TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      return _buildClientCard(filtered[index]);
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSummaryChip({
    required _SemaphoreFilter filter,
    required String label,
    required int count,
    required Color color,
  }) {
    final isSelected = _selectedFilter == filter;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() {
          _selectedFilter = isSelected ? _SemaphoreFilter.all : filter;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : NesoColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : const Color(0xFF2A2A2A),
            width: isSelected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClientCard(ClientInstallmentSemaphoreItem item) {
    final color = _statusColor(item.status);
    final label = _statusLabel(item.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2A2A2A), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.clientName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (item.clientEmail.isNotEmpty || item.clientPhone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (item.clientEmail.isNotEmpty) item.clientEmail,
                if (item.clientPhone.isNotEmpty) item.clientPhone,
              ].join(' · '),
              style: const TextStyle(
                color: NesoColors.textMuted,
                fontSize: 11,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const Divider(color: Color(0xFF2C2C2C), height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Próxima: ${_formatDate(item.nextDueDate)}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Pendiente: \$${item.pendingAmountUSD.toStringAsFixed(2)}',
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.nextInstallmentTitle,
                  style: const TextStyle(
                    color: NesoColors.textMuted,
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                item.overdueCount > 0
                    ? '${item.overdueCount} vencida(s) · ${item.pendingCount} total'
                    : '${item.pendingCount} cuota(s) activa(s)',
                style: const TextStyle(
                  color: NesoColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
