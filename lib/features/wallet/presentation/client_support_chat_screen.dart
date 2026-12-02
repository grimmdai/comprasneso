import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/chat/data/chat_attachment_service.dart';
import 'package:comprasneso/features/chat/presentation/widgets/chat_liquid_theme.dart';
import 'package:comprasneso/features/chat/presentation/widgets/floating_liquid_composer.dart';
import 'package:comprasneso/features/chat/presentation/widgets/typing_dots_bubble.dart';
import '../data/client_support_service.dart';

class _BotTurn {
  final String? userChoice;
  final String botReply;
  final String topicLabel;

  const _BotTurn({
    this.userChoice,
    required this.botReply,
    required this.topicLabel,
  });
}

class ClientSupportChatScreen extends StatefulWidget {
  final String? ticketId;

  const ClientSupportChatScreen({
    super.key,
    this.ticketId,
  });

  @override
  State<ClientSupportChatScreen> createState() =>
      _ClientSupportChatScreenState();
}

class _ClientSupportChatScreenState extends State<ClientSupportChatScreen>
    with WidgetsBindingObserver {
  final ClientSupportService _supportService = ClientSupportService();
  final ChatAttachmentService _attachmentService = ChatAttachmentService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String? _activeTicketId;
  bool _agentMode = false;
  bool _sending = false;
  bool _creatingTicket = false;
  ChatAttachmentPayload? _pendingAttachment;
  Timer? _typingDebounce;
  bool _isCurrentlyTyping = false;

  final List<_BotTurn> _botTurns = [
    const _BotTurn(
      topicLabel: 'Consulta general',
      botReply:
          '¡Hola! Soy el asistente de Compras NESO. Selecciona una opción para orientarte; si necesitas atención humana, podrás contactar con un agente de soporte:',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onTextChanged);

    if (widget.ticketId != null && widget.ticketId!.isNotEmpty) {
      _activeTicketId = widget.ticketId;
      _agentMode = true;
      _supportService.setClientOnline(widget.ticketId!, true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final tid = _activeTicketId;
    if (tid == null) return;
    if (state == AppLifecycleState.resumed) {
      _supportService.setClientOnline(tid, true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _setTypingState(false);
      _supportService.setClientOnline(tid, false);
    }
  }

  void _onTextChanged() {
    final tid = _activeTicketId;
    if (!_agentMode || tid == null) return;

    final hasText = _controller.text.trim().isNotEmpty;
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
    final tid = _activeTicketId;
    if (tid == null || _isCurrentlyTyping == typing) return;
    _isCurrentlyTyping = typing;
    unawaited(_supportService.setClientTyping(tid, typing));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typingDebounce?.cancel();
    _controller.removeListener(_onTextChanged);
    final tid = _activeTicketId;
    if (tid != null) {
      unawaited(_supportService.setClientTyping(tid, false));
      unawaited(_supportService.setClientOnline(tid, false));
    }
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _selectBotOption(BotOptionItem option) {
    setState(() {
      _botTurns.add(
        _BotTurn(
          userChoice: option.label,
          botReply: option.botReply,
          topicLabel: option.label,
        ),
      );
    });
    _scrollToBottom();
  }

  Future<void> _contactSupportAgent(String topicLabel, String botContext) async {
    if (_creatingTicket) return;
    setState(() => _creatingTicket = true);

    try {
      final createdId = await _supportService.createAgentTicket(
        topicLabel: topicLabel,
        initialBotSummary: botContext,
      );
      if (createdId != null && mounted) {
        setState(() {
          _activeTicketId = createdId;
          _agentMode = true;
        });
        await _supportService.setClientOnline(createdId, true);
        _scrollToBottom();
      }
    } finally {
      if (mounted) {
        setState(() => _creatingTicket = false);
      }
    }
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

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final tid = _activeTicketId;
    if (!_agentMode || tid == null || _sending) return;

    final text = _controller.text.trim();
    final attachment = _pendingAttachment;
    if (text.isEmpty && attachment == null) return;

    setState(() => _sending = true);
    _typingDebounce?.cancel();
    _setTypingState(false);

    try {
      await _supportService.sendTicketMessage(
        ticketId: tid,
        text: text,
        attachment: attachment,
      );
      _controller.clear();
      setState(() => _pendingAttachment = null);
      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSession = _supportService.currentUserId != null;

    return Scaffold(
      backgroundColor: NesoColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.45),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: _agentMode && _activeTicketId != null
            ? StreamBuilder<DocumentSnapshot>(
                stream: _supportService.getTicketDocStream(_activeTicketId!),
                builder: (context, snap) {
                  final data = snap.data?.data() as Map<String, dynamic>?;
                  final subject =
                      (data?['subject'] ?? 'Ticket de soporte').toString();
                  final status = (data?['status'] ?? 'active').toString();
                  final adminOnline = data?['adminOnline'] == true;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject,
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
                              color: status == 'finalized'
                                  ? Colors.grey
                                  : (adminOnline
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFFF88802)),
                            ),
                          ),
                          Text(
                            status == 'finalized'
                                ? 'Ticket finalizado'
                                : (adminOnline
                                    ? 'Soporte en línea'
                                    : 'Soporte no conectado'),
                            style: TextStyle(
                              color: status == 'finalized'
                                  ? Colors.white60
                                  : (adminOnline
                                      ? const Color(0xFF4ADE80)
                                      : const Color(0xFFF88802)),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              )
            : const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Asistente y Soporte NESO',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Selecciona una opción o pide un agente',
                    style: TextStyle(
                      color: Color(0xFFF88802),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
      body: ChatWallpaperBackdrop(
        child: SafeArea(
          child: !hasSession
              ? const Center(
                  child: Text(
                    'Inicia sesión para usar soporte.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                )
              : !_agentMode || _activeTicketId == null
                  ? _buildBotConversation()
                  : _buildAgentTicketConversation(_activeTicketId!),
        ),
      ),
    );
  }

  Widget _buildBotConversation() {
    final lastTurn = _botTurns.last;

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        for (final turn in _botTurns) ...[
          if (turn.userChoice != null)
            LiquidChatBubble(
              text: turn.userChoice!,
              isOutgoing: true,
            ),
          LiquidChatBubble(
            text: turn.botReply,
            isOutgoing: false,
          ),
        ],
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ClientSupportService.initialBotOptions.map((opt) {
            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _selectBotOption(opt),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF2A2A2A).withValues(alpha: 0.8),
                  ),
                ),
                child: Text(
                  opt.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF88802),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
            onPressed: _creatingTicket
                ? null
                : () => _contactSupportAgent(
                      lastTurn.topicLabel,
                      lastTurn.botReply,
                    ),
            icon: _creatingTicket
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                : const Icon(Icons.support_agent_rounded, size: 20),
            label: Text(
              _creatingTicket
                  ? 'Abriendo ticket...'
                  : 'Contactar con un agente de soporte',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAgentTicketConversation(String ticketId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _supportService.getTicketDocStream(ticketId),
      builder: (context, ticketSnap) {
        final ticketData = ticketSnap.data?.data() as Map<String, dynamic>?;
        final status = (ticketData?['status'] ?? 'active').toString();
        final isFinalized = status == 'finalized';
        final adminTyping = !isFinalized && (ticketData?['adminTyping'] == true);

        return Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _supportService.getTicketMessagesStream(ticketId),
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

                  final docs = snapshot.data?.docs ?? const [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          'Describe tu problema y adjunta capturas si es necesario.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final msg = docs[index].data() as Map<String, dynamic>;
                      final role = (msg['senderRole'] ?? 'client').toString();
                      final text = (msg['text'] ?? '').toString();

                      return LiquidChatBubble(
                        text: text,
                        isOutgoing: role == 'client',
                        attachmentKind: msg['attachmentKind']?.toString(),
                        attachmentName: msg['attachmentName']?.toString(),
                        attachmentBase64: msg['attachmentBase64']?.toString(),
                      );
                    },
                  );
                },
              ),
            ),
            if (adminTyping)
              const TypingDotsBubble(label: 'Soporte está escribiendo...'),
            if (isFinalized)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: const Text(
                  'Este ticket ha sido marcado como finalizado. Si necesitas ayuda adicional, abre un nuevo ticket.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              )
            else
              FloatingLiquidComposer(
                controller: _controller,
                isSending: _sending,
                hintText:
                    'Describe tu problema o adjunta capturas...',
                onCameraTap: _handleCamera,
                onAttachmentTap: _handleAttachment,
                pendingAttachment: _pendingAttachment,
                onClearAttachment: () =>
                    setState(() => _pendingAttachment = null),
                onSend: _sendMessage,
              ),
          ],
        );
      },
    );
  }
}
