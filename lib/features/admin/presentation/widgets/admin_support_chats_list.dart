import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_support_service.dart';
import '../screens/admin_support_chat_detail_screen.dart';

class AdminSupportChatsList extends StatelessWidget {
  final AdminSupportService supportService;

  const AdminSupportChatsList({
    super.key,
    required this.supportService,
  });

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp is Timestamp) {
      final dt = timestamp.toDate();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: supportService.getSupportChatsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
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
              'Error cargando soporte: ${snapshot.error}',
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            decoration: BoxDecoration(
              color: NesoColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF2A2A2A)),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.support_agent_rounded,
                  color: NesoColors.textMuted,
                  size: 38,
                ),
                SizedBox(height: 8),
                Text(
                  'Aún no hay conversaciones de soporte',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: NesoColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final chatId = doc.id;
            final clientName =
                (data['clientName'] ?? data['userName'] ?? 'Cliente NESO')
                    .toString();
            final clientEmail = (data['clientEmail'] ?? '').toString();
            final lastMessage =
                (data['lastMessage'] ?? 'Sin mensajes aún').toString();
            final unreadCount = _toInt(data['unreadForAdmin']);
            final timeLabel = _formatTime(data['updatedAt']);
            final hasUnread = unreadCount > 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasUnread
                      ? NesoColors.primary.withValues(alpha: 0.65)
                      : const Color(0xFF2A2A2A),
                  width: hasUnread ? 1.3 : 1.0,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminSupportChatDetailScreen(
                        chatId: chatId,
                        clientName: clientName,
                        clientEmail: clientEmail,
                        supportService: supportService,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor:
                            NesoColors.primary.withValues(alpha: 0.16),
                        child: Text(
                          clientName.isNotEmpty
                              ? clientName[0].toUpperCase()
                              : 'C',
                          style: const TextStyle(
                            color: NesoColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    clientName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (timeLabel.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    timeLabel,
                                    style: const TextStyle(
                                      color: NesoColors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (clientEmail.isNotEmpty) ...[
                              const SizedBox(height: 1),
                              Text(
                                clientEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: NesoColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    lastMessage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: hasUnread
                                          ? Colors.white
                                          : NesoColors.textMuted,
                                      fontSize: 12,
                                      fontWeight: hasUnread
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                                if (hasUnread) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: NesoColors.primary,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$unreadCount',
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
