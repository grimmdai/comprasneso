import 'dart:ui';
import 'package:flutter/material.dart';

class ChatAttachmentPayload {
  final String kind; // 'image' | 'file'
  final String fileName;
  final String base64Data;

  const ChatAttachmentPayload({
    required this.kind,
    required this.fileName,
    required this.base64Data,
  });
}

class FloatingLiquidComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool isSending;
  final String hintText;
  final VoidCallback onSend;
  final VoidCallback? onCameraTap;
  final VoidCallback? onAttachmentTap;
  final ChatAttachmentPayload? pendingAttachment;
  final VoidCallback? onClearAttachment;
  final double height;

  const FloatingLiquidComposer({
    super.key,
    required this.controller,
    required this.onSend,
    this.onCameraTap,
    this.onAttachmentTap,
    this.pendingAttachment,
    this.onClearAttachment,
    this.isSending = false,
    this.hintText = 'Escribe un mensaje...',
    this.height = 48.0,
  });

  static const Color _nesoOrange = Color(0xFFF88802);

  @override
  Widget build(BuildContext context) {
    final BorderRadius pillRadius = BorderRadius.circular(height / 2);

    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pendingAttachment != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8, right: 58),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.52),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _nesoOrange.withValues(alpha: 0.75),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        pendingAttachment!.kind == 'image'
                            ? Icons.image_rounded
                            : Icons.insert_drive_file_rounded,
                        size: 18,
                        color: _nesoOrange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          pendingAttachment!.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (onClearAttachment != null)
                        GestureDetector(
                          onTap: onClearAttachment,
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Colors.white70,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Cápsula glassmorphism flotante (cámara + clip + input)
              Expanded(
                child: SizedBox(
                  height: height,
                  child: ClipRRect(
                    borderRadius: pillRadius,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: pillRadius,
                          border: Border.all(
                            color: const Color(0xFF2A2A2A)
                                .withValues(alpha: 0.75),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            _GlassActionButton(
                              icon: Icons.camera_alt_rounded,
                              tooltip: 'Cámara',
                              onTap: onCameraTap,
                            ),
                            _GlassActionButton(
                              icon: Icons.attach_file_rounded,
                              tooltip: 'Adjuntar',
                              onTap: onAttachmentTap,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: TextField(
                                controller: controller,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                ),
                                maxLines: 1,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => onSend(),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: hintText,
                                  hintStyle: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    fontSize: 12.5,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 10,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // 2. Botón circular #F88802 glassmorphism separado (misma altura)
              SizedBox(
                width: height,
                height: height,
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: isSending ? null : onSend,
                        customBorder: const CircleBorder(),
                        child: Ink(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _nesoOrange.withValues(alpha: 0.85),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                              width: 1.2,
                            ),
                          ),
                          child: Center(
                            child: isSending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black,
                                    ),
                                  )
                                : const Icon(
                                    Icons.send_rounded,
                                    size: 19,
                                    color: Colors.black,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _GlassActionButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        padding: EdgeInsets.zero,
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(
          icon,
          size: 19,
          color: Colors.white.withValues(alpha: 0.88),
        ),
      ),
    );
  }
}
