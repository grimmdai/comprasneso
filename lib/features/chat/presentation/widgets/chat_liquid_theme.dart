import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';

class ChatWallpaperBackdrop extends StatelessWidget {
  final Widget child;

  const ChatWallpaperBackdrop({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/chat_bg_curves.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: const Color(0xFF0A0A0C),
          ),
        ),
        child,
      ],
    );
  }
}

class LiquidChatBubble extends StatelessWidget {
  final String text;
  final bool isOutgoing;
  final String? timeLabel;
  final String? attachmentBase64;
  final String? attachmentName;
  final String? attachmentKind;

  const LiquidChatBubble({
    super.key,
    required this.text,
    required this.isOutgoing,
    this.timeLabel,
    this.attachmentBase64,
    this.attachmentName,
    this.attachmentKind,
  });

  static const Color _nesoOrange = Color(0xFFF88802);

  Uint8List? _decodeBytes(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final clean = raw.contains(',') ? raw.split(',').last.trim() : raw.trim();
    try {
      final bytes = base64Decode(clean);
      return bytes.isNotEmpty ? bytes : null;
    } catch (_) {
      return null;
    }
  }

  Widget? _buildAttachment(Uint8List? bytes) {
    final kind = (attachmentKind ?? '').toLowerCase();
    final fileName = (attachmentName ?? 'Archivo adjunto').trim();

    if (bytes != null && (kind == 'image' || kind == 'photo' || kind.isEmpty)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          bytes,
          width: 210,
          height: 150,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFileChip(fileName, isImage: true),
        ),
      );
    }

    if (fileName.isNotEmpty && attachmentBase64 != null) {
      return _buildFileChip(fileName, isImage: false);
    }

    return null;
  }

  Widget _buildFileChip(String fileName, {required bool isImage}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF2A2A2A).withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isImage ? Icons.image_rounded : Icons.insert_drive_file_rounded,
            size: 18,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decodeBytes(attachmentBase64);
    final attachmentWidget = _buildAttachment(bytes);

    final BorderRadius radius = isOutgoing
        ? const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(6),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(18),
          );

    return Align(
      alignment: isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 9),
              decoration: BoxDecoration(
                borderRadius: radius,
                color: isOutgoing
                    ? _nesoOrange.withValues(alpha: 0.78)
                    : Colors.black.withValues(alpha: 0.42),
                border: Border.all(
                  color: isOutgoing
                      ? _nesoOrange.withValues(alpha: 0.95)
                      : const Color(0xFF2A2A2A).withValues(alpha: 0.75),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: isOutgoing
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (attachmentWidget != null) ...[
                    attachmentWidget,
                    if (text.isNotEmpty) const SizedBox(height: 8),
                  ],
                  if (text.isNotEmpty)
                    Text(
                      text,
                      style: TextStyle(
                        color: isOutgoing ? Colors.black : Colors.white,
                        fontSize: 13.5,
                        height: 1.35,
                        fontWeight:
                            isOutgoing ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  if (timeLabel != null && timeLabel!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      timeLabel!,
                      style: TextStyle(
                        color: isOutgoing
                            ? Colors.black.withValues(alpha: 0.72)
                            : Colors.white.withValues(alpha: 0.6),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
