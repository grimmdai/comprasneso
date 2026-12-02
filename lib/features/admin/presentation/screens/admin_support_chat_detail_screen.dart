import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/chat/data/chat_attachment_service.dart';
import 'package:comprasneso/features/chat/presentation/widgets/chat_liquid_theme.dart';
import 'package:comprasneso/features/chat/presentation/widgets/floating_liquid_composer.dart';
import 'package:comprasneso/features/chat/presentation/widgets/typing_dots_bubble.dart';
import '../../data/admin_support_service.dart';

class AdminSupportChatDetailScreen extends StatefulWidget {
  final String chatId;
  final String clientName;
  final String clientEmail;
  final AdminSupportService supportService;

  const AdminSupportChatDetailScreen({
    super.key,
    required this.chatId,
    required this.clientName,
    required this.clientEmail,
    required this.supportService,
  });

  @override
  State<AdminSupportChatDetailScreen> createState() =>
      _AdminSupportChatDetailScreenState();
}

class _AdminSupportChatDetailScreenState
    extends State<AdminSupportChatDetailScreen> with WidgetsBindingObserver {
  final ChatAttachmentService _attachmentService = ChatAttachmentService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ChatAttachmentPayload? _pendingAttachment;
  bool _sending = false;
  bool _finalizing = false;
  Timer? _typingDebounce;
  bool _isCurrentlyTyping = false;

  static const List<String> _quickReplies = [
    '¡Hola! Estamos revisando tu ticket en este momento.',
    'Por favor compártenos el comprobante o número de referencia.',
    'Tu caso ha sido validado y atendido.',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _messageController.addListener(_onTextChanged);
    widget.supportService.markChatAsRead(widget.chatId);
    widget.supportService.setAdminOnline(widget.chatId, true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.supportService.setAdminOnline(widget.chatId, true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _setTypingState(false);
      widget.supportService.setAdminOnline(widget.chatId, false);
    }
  }

  void _onTextChanged() {
    final hasText = _messageController.text.trim().isNotEmpty;
    if (hasText && !_isCurrentlyTyping) {
      _setTypingState(true);
    }

    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        _setTypingState(false);
      }
    });
  }

  void _setTypingState(bool typing) {
    if (_isCurrentlyTyping == typing) return;
    _isCurrentlyTyping = typing;
    unawaited(widget.supportService.setAdminTyping(widget.chatId, typing));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typingDebounce?.cancel();
    _messageController.removeListener(_onTextChanged);
    unawaited(widget.supportService.setAdminTyping(widget.chatId, false));
    unawaited(widget.supportService.setAdminOnline(widget.chatId, false));
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleCamera() async {
    final picked = await _attachmentService.pickFromCamera();
    if (picked != null && mounted) {
      setState(() => _pendingAttachment = picked);
    }
  }

  Future<void> _handleAttachment() async {
    final picked = await _attachmentService.pickAttachment(context);
    if (picked != null && mounted) {
      setState(() => _pendingAttachment = picked);
    }
  }

  Future<void> _finalizeTicket() async {
    if (_finalizing) return;
    setState(() => _finalizing = true);
    try {
      await widget.supportService.finalizeTicket(widget.chatId);
    } finally {
      if (mounted) {
        setState(() => _finalizing = false);
      }
    }
  }

  Future<void> _sendMessage([String? customText]) async {
    final text = (customText ?? _messageController.text).trim();
    final attachment = customText == null ? _pendingAttachment : null;
    if ((text.isEmpty && attachment == null) || _sending) return;

    setState(() => _sending = true);
    _typingDebounce?.cancel();
    _setTypingState(false);

    try {
      await widget.supportService.sendAdminReply(
        chatId: widget.chatId,
        text: text,
        attachment: attachment,
      );
      if (customText == null) {
        _messageController.clear();
        setState(() => _pendingAttachment = null);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent + 80,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: widget.supportService.getTicketStream(widget.chatId),
      builder: (context, ticketSnap) {
        final ticketData = ticketSnap.data?.data() as Map<String, dynamic>?;
        final status = (ticketData?['status'] ?? 'active').toString();
        final isFinalized = status == 'finalized';
        final clientOnline = ticketData?['clientOnline'] == true;
        final clientTyping =
            !isFinalized && (ticketData?['clientTyping'] == true);
        final subject = (ticketData?['subject'] ?? '').toString();

        return Scaffold(
          backgroundColor: NesoColors.background,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.black.withValues(alpha: 0.45),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.clientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: clientOnline
                            ? const Color(0xFF22C55E)
                            : Colors.white38,
                      ),
                    ),
                    Text(
                      clientOnline ? 'Cliente en línea' : 'Cliente desconectado',
                      style: TextStyle(
                        color: clientOnline
                            ? const Color(0xFF4ADE80)
                            : Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subject.isNotEmpty) ...[
                      const Text(
                        ' · ',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                      Flexible(
                        child: Text(
                          subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFF88802),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            actions: [
              if (!isFinalized)
                TextButton.icon(
                  onPressed: _finalizing ? null : _finalizeTicket,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: Color(0xFFF88802),
                  ),
                  label: Text(
                    _finalizing ? 'Cerrando...' : 'Finalizar',
                    style: const TextStyle(
                      color: Color(0xFFF88802),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Center(
                    child: Text(
                      'Finalizado',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: ChatWallpaperBackdrop(
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: widget.supportService
                          .getMessagesStream(widget.chatId),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                                ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFFF88802),
                              strokeWidth: 2.2,
                            ),
                          );
                        }

                        final docs = snapshot.data?.docs ?? const [];
                        if (docs.isEmpty) {
                          return const Center(
                            child: Text(
                              'No hay mensajes en este ticket todavía.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final msg =
                                docs[index].data() as Map<String, dynamic>;
                            final isAdmin =
                                (msg['senderRole'] ?? 'client').toString() ==
                                    'admin';
                            final text = (msg['text'] ?? '').toString();

                            return LiquidChatBubble(
                              text: text,
                              isOutgoing: isAdmin,
                              attachmentKind:
                                  msg['attachmentKind']?.toString(),
                              attachmentName:
                                  msg['attachmentName']?.toString(),
                              attachmentBase64:
                                  msg['attachmentBase64']?.toString(),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  if (clientTyping)
                    TypingDotsBubble(
                      label: '${widget.clientName} está escribiendo...',
                    ),
                  if (isFinalized)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: const Text(
                        'Ticket finalizado. No se pueden enviar más mensajes en este hilo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                        ),
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        itemCount: _quickReplies.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final reply = _quickReplies[index];
                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _sendMessage(reply),
                            child: Container(
                              alignment: Alignment.center,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFF2A2A2A)
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                              child: Text(
                                reply,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFF88802),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    FloatingLiquidComposer(
                      controller: _messageController,
                      isSending: _sending,
                      hintText: 'Escribe una respuesta para el cliente...',
                      onCameraTap: _handleCamera,
                      onAttachmentTap: _handleAttachment,
                      pendingAttachment: _pendingAttachment,
                      onClearAttachment: () =>
                          setState(() => _pendingAttachment = null),
                      onSend: () => _sendMessage(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
