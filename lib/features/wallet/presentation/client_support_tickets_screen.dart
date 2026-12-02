import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/chat/presentation/widgets/chat_liquid_theme.dart';
import '../data/client_support_service.dart';
import 'client_support_chat_screen.dart';

class ClientSupportTicketsScreen extends StatelessWidget {
  const ClientSupportTicketsScreen({super.key});

  String _formatTimestamp(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate().toLocal();
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month · $hour:$min';
  }

  @override
  Widget build(BuildContext context) {
    final service = ClientSupportService();
    final hasSession = service.currentUserId != null;

    return Scaffold(
      backgroundColor: NesoColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.45),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tickets de Soporte',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Tus conversaciones y estado de cada caso',
              style: TextStyle(
                color: Color(0xFFF88802),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: hasSession
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFFF88802),
              foregroundColor: Colors.black,
              icon: const Icon(Icons.add_comment_rounded),
              label: const Text(
                'Nuevo ticket',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ClientSupportChatScreen(),
                  ),
                );
              },
            )
          : null,
      body: ChatWallpaperBackdrop(
        child: SafeArea(
          child: !hasSession
              ? const Center(
                  child: Text(
                    'Inicia sesión para consultar tus tickets de soporte.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: service.getClientTicketsStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFF88802),
                          strokeWidth: 2.2,
                        ),
                      );
                    }

                    final docs = List<QueryDocumentSnapshot>.from(
                      snapshot.data?.docs ?? const [],
                    );
                    docs.sort((a, b) {
                      final ta = (a.data() as Map<String, dynamic>)['updatedAt']
                          as Timestamp?;
                      final tb = (b.data() as Map<String, dynamic>)['updatedAt']
                          as Timestamp?;
                      return (tb?.millisecondsSinceEpoch ?? 0)
                          .compareTo(ta?.millisecondsSinceEpoch ?? 0);
                    });

                    if (docs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFF88802)
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.support_agent_rounded,
                                  size: 32,
                                  color: Color(0xFFF88802),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No tienes tickets creados todavía',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Crea un nuevo ticket para iniciar con el asistente automático y, si lo requieres, abrir un chat con un agente.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFF88802),
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ClientSupportChatScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.add_comment_rounded),
                                label: const Text(
                                  'Crear nuevo ticket',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 92),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final ticketId = docs[index].id;
                        final subject =
                            (data['subject'] ?? 'Consulta de soporte').toString();
                        final lastMessage =
                            (data['lastMessage'] ?? '').toString();
                        final status =
                            (data['status'] ?? 'active').toString();
                        final isFinalized = status == 'finalized';
                        final updatedAt = data['updatedAt'] as Timestamp?;
                        final unread =
                            (data['unreadForClient'] as num?)?.toInt() ?? 0;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.50),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isFinalized
                                  ? const Color(0xFF2A2A2A)
                                      .withValues(alpha: 0.8)
                                  : const Color(0xFFF88802)
                                      .withValues(alpha: 0.75),
                              width: 1.2,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ClientSupportChatScreen(
                                    ticketId: ticketId,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 10,
                                        height: 10,
                                        margin: const EdgeInsets.only(right: 8),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isFinalized
                                              ? Colors.white38
                                              : const Color(0xFF22C55E),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          subject,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isFinalized
                                              ? Colors.white
                                                  .withValues(alpha: 0.12)
                                              : const Color(0xFFF88802)
                                                  .withValues(alpha: 0.22),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: isFinalized
                                                ? Colors.white24
                                                : const Color(0xFFF88802)
                                                    .withValues(alpha: 0.6),
                                          ),
                                        ),
                                        child: Text(
                                          isFinalized ? 'Finalizado' : 'Activo',
                                          style: TextStyle(
                                            color: isFinalized
                                                ? Colors.white70
                                                : const Color(0xFFF88802),
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    lastMessage.isNotEmpty
                                        ? lastMessage
                                        : 'Toca para abrir la conversación',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12.5,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        isFinalized
                                            ? 'Solo lectura · Chat cerrado'
                                            : 'Toca para continuar el chat',
                                        style: TextStyle(
                                          color: isFinalized
                                              ? Colors.white54
                                              : const Color(0xFFF88802),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          if (!isFinalized && unread > 0)
                                            Container(
                                              margin: const EdgeInsets.only(
                                                  right: 8),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF88802),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                '$unread',
                                                style: const TextStyle(
                                                  color: Colors.black,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          Text(
                                            _formatTimestamp(updatedAt),
                                            style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}
