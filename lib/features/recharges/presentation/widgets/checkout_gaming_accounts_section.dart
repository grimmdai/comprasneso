import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/presentation/widgets/add_gaming_account_bottom_sheet.dart';

class CheckoutGamingAccountsSection extends StatefulWidget {
  final String serviceName;
  final Map? selectedAccount;
  final Function(Map) onAccountSelected;
  final VoidCallback onAccountAdded;

  const CheckoutGamingAccountsSection({
    super.key,
    required this.serviceName,
    required this.selectedAccount,
    required this.onAccountSelected,
    required this.onAccountAdded,
  });

  @override
  State<CheckoutGamingAccountsSection> createState() =>
      _CheckoutGamingAccountsSectionState();
}

class _CheckoutGamingAccountsSectionState
    extends State<CheckoutGamingAccountsSection> {
  final List _localAddedAccounts = [];

  String _normalizeKey(dynamic raw) {
    return (raw ?? '')
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _matchesService(dynamic gameField) {
    final targetKey = _normalizeKey(widget.serviceName);
    if (targetKey.isEmpty) return true;
    final itemKey = _normalizeKey(gameField);
    if (itemKey.isEmpty) return false;
    return itemKey == targetKey ||
        itemKey.contains(targetKey) ||
        targetKey.contains(itemKey);
  }

  Future<void> _showAddGamingAccountModal(BuildContext context) async {
    final created = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NesoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => AddGamingAccountBottomSheet(
        initialGame: widget.serviceName,
      ),
    );

    if (!mounted) return;

    if (created != null && created is Map) {
      final createdMap = Map<String, dynamic>.from(created);
      setState(() {
        _localAddedAccounts.removeWhere(
          (item) =>
              item['identifier'] == createdMap['identifier'] &&
              _normalizeKey(item['game']) == _normalizeKey(createdMap['game']),
        );
        _localAddedAccounts.insert(0, createdMap);
      });
      if (_matchesService(createdMap['game'])) {
        widget.onAccountSelected(createdMap);
      }
    }
    widget.onAccountAdded();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Cuenta de Destino (${widget.serviceName}) *',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _showAddGamingAccountModal(context),
              icon: const Icon(
                Icons.add_rounded,
                size: 16,
                color: NesoColors.primary,
              ),
              label: const Text(
                'Añadir otra',
                style: TextStyle(color: NesoColors.primary, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 92,
          child: StreamBuilder<QuerySnapshot>(
            stream: user != null
                ? FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .collection('gaming_accounts')
                    .snapshots()
                : const Stream.empty(),
            builder: (context, snapshot) {
              final List mergedAccounts = [];
              final seenKeys = <String>{};

              if (snapshot.hasData) {
                for (final doc in snapshot.data!.docs) {
                  final data = Map<String, dynamic>.from(
                    doc.data() as Map<String, dynamic>,
                  );
                  if (!_matchesService(data['game'])) continue;
                  final key =
                      '${_normalizeKey(data['game'])}_${data['identifier']}';
                  if (seenKeys.add(key)) {
                    mergedAccounts.add(data);
                  }
                }
              }

              for (final local in _localAddedAccounts) {
                if (!_matchesService(local['game'])) continue;
                final key =
                    '${_normalizeKey(local['game'])}_${local['identifier']}';
                if (seenKeys.add(key)) {
                  mergedAccounts.insert(0, local);
                }
              }

              if (mergedAccounts.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: NesoColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.redAccent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Center(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: NesoColors.primary),
                      ),
                      onPressed: () => _showAddGamingAccountModal(context),
                      icon: const Icon(
                        Icons.sports_esports_rounded,
                        color: NesoColors.primary,
                      ),
                      label: Text(
                        'Registra tu cuenta de ${widget.serviceName} aquí',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: mergedAccounts.length,
                itemBuilder: (context, index) {
                  final data = mergedAccounts[index] as Map<String, dynamic>;
                  final bool isSelected = widget.selectedAccount != null &&
                      widget.selectedAccount!['identifier'] ==
                          data['identifier'] &&
                      _normalizeKey(widget.selectedAccount!['game']) ==
                          _normalizeKey(data['game']);

                  return GestureDetector(
                    onTap: () => widget.onAccountSelected(data),
                    child: Container(
                      width: 185,
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? NesoColors.primary.withValues(alpha: 0.16)
                            : NesoColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? NesoColors.primary
                              : const Color(0xFF2A2A2A),
                          width: isSelected ? 1.5 : 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            (data['game'] ?? widget.serviceName).toString(),
                            style: const TextStyle(
                              color: NesoColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (data['nickname']?.toString().isNotEmpty == true)
                                ? data['nickname'].toString()
                                : (data['identifier'] ?? '').toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ID: ${data['identifier'] ?? ''}',
                            style: const TextStyle(
                              color: NesoColors.textMuted,
                              fontSize: 10,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
