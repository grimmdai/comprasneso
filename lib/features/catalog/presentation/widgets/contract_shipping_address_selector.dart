import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/presentation/widgets/add_shipping_address_bottom_sheet.dart';

class ContractShippingAddressSelector extends StatefulWidget {
  final String userId;
  final String? selectedAddressId;
  final Map<String, dynamic>? selectedAddressData;
  final String formattedSummary;
  final void Function(Map<String, dynamic>) onAddressSelected;

  const ContractShippingAddressSelector({
    super.key,
    required this.userId,
    required this.selectedAddressId,
    required this.selectedAddressData,
    required this.formattedSummary,
    required this.onAddressSelected,
  });

  @override
  State<ContractShippingAddressSelector> createState() =>
      _ContractShippingAddressSelectorState();
}

class _ContractShippingAddressSelectorState
    extends State<ContractShippingAddressSelector> {
  Stream<QuerySnapshot>? _addressesStream;
  String? _currentStreamUserId;
  String? _pendingSelectId;
  Set<String> _knownDocIds = <String>{};
  bool _hasLoadedInitialList = false;

  @override
  void initState() {
    super.initState();
    _initStreamIfNeeded();
  }

  @override
  void didUpdateWidget(covariant ContractShippingAddressSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _knownDocIds = <String>{};
      _hasLoadedInitialList = false;
      _pendingSelectId = null;
      _initStreamIfNeeded();
    }
  }

  void _initStreamIfNeeded() {
    if (widget.userId.isEmpty) {
      _addressesStream = null;
      _currentStreamUserId = null;
      return;
    }
    if (_currentStreamUserId != widget.userId || _addressesStream == null) {
      _currentStreamUserId = widget.userId;
      _addressesStream = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('shipping_addresses')
          .snapshots();
    }
  }

  Future<void> _openAddAddressSheet(BuildContext context) async {
    if (widget.userId.isEmpty) return;

    final createdId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NesoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const AddShippingAddressBottomSheet(),
    );

    if (!mounted) return;

    if (createdId != null && createdId.isNotEmpty) {
      _pendingSelectId = createdId;
      try {
        final docSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .collection('shipping_addresses')
            .doc(createdId)
            .get();

        if (!mounted || !docSnap.exists) return;
        _pendingSelectId = null;
        widget.onAddressSelected({
          'id': docSnap.id,
          ...Map<String, dynamic>.from(docSnap.data()!),
        });
      } catch (e) {
        debugPrint('Error al obtener dirección recién creada: $e');
      }
    }
  }

  void _syncSelectionWithDocs(List<QueryDocumentSnapshot> docs) {
    final currentIds = docs.map((d) => d.id).toSet();

    if (_pendingSelectId != null) {
      for (final doc in docs) {
        if (doc.id == _pendingSelectId) {
          _pendingSelectId = null;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            widget.onAddressSelected({
              'id': doc.id,
              ...Map<String, dynamic>.from(doc.data() as Map),
            });
          });
          break;
        }
      }
    } else if (_hasLoadedInitialList) {
      final newlyAdded = currentIds.difference(_knownDocIds);
      if (newlyAdded.isNotEmpty) {
        final newId = newlyAdded.first;
        final newDoc = docs.firstWhere((d) => d.id == newId);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          widget.onAddressSelected({
            'id': newDoc.id,
            ...Map<String, dynamic>.from(newDoc.data() as Map),
          });
        });
      }
    }

    _knownDocIds = currentIds;
    _hasLoadedInitialList = true;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userId.isEmpty || _addressesStream == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: NesoColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
        ),
        child: const Text(
          'Inicia sesión para seleccionar o registrar una dirección de envío.',
          style: TextStyle(color: Colors.redAccent, fontSize: 12),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _addressesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: NesoColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: NesoColors.primary,
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        _syncSelectionWithDocs(docs);

        if (docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: NesoColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Colors.redAccent, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No tienes direcciones de envío guardadas. Agrega una para continuar.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: NesoColors.primary,
                      side: const BorderSide(color: NesoColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => _openAddAddressSheet(context),
                    icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                    label: const Text(
                      'Agregar Dirección de Envío',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final validIds = docs.map((d) => d.id).toSet();
        final activeId = (widget.selectedAddressId != null &&
                validIds.contains(widget.selectedAddressId))
            ? widget.selectedAddressId
            : null;

        final dropdownItems = docs.map((doc) {
          final map = doc.data() as Map<String, dynamic>;
          final title = (map['title'] ?? 'Dirección').toString();
          final type = (map['type'] ?? 'Oficina Zoom').toString();
          final city = (map['city'] ?? '').toString();
          final state = (map['state'] ?? '').toString();
          final labelText = city.isNotEmpty || state.isNotEmpty
              ? '$title ($type · $city, $state)'
              : '$title ($type)';

          return DropdownMenuItem<String>(
            value: doc.id,
            child: Text(
              labelText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          );
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: activeId != null
                      ? NesoColors.primary
                      : Colors.redAccent.withValues(alpha: 0.6),
                  width: 1.2,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: activeId,
                  isExpanded: true,
                  dropdownColor: NesoColors.surface,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: NesoColors.primary,
                  ),
                  hint: const Text(
                    'Selecciona una dirección de envío *',
                    style: TextStyle(color: Colors.redAccent, fontSize: 13),
                  ),
                  items: dropdownItems,
                  onChanged: (value) {
                    if (value == null) return;
                    final chosenDoc = docs.firstWhere((d) => d.id == value);
                    widget.onAddressSelected({
                      'id': chosenDoc.id,
                      ...Map<String, dynamic>.from(chosenDoc.data() as Map),
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _openAddAddressSheet(context),
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  size: 16,
                  color: NesoColors.primary,
                ),
                label: const Text(
                  'Añadir otra dirección',
                  style: TextStyle(
                    color: NesoColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            if (activeId != null && widget.selectedAddressData != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: NesoColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  widget.formattedSummary,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
          ],
        );
      },
    );
  }
}
