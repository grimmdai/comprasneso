import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class OrderBottomCtaBar extends StatelessWidget {
  final bool isAvailable;
  final int installments;
  final String frequency;
  final double displayAmount;
  final VoidCallback? onPressed;

  const OrderBottomCtaBar({
    super.key,
    required this.isAvailable,
    required this.installments,
    required this.frequency,
    required this.displayAmount,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset + 12),
      child: Row(
        children: [
          // 35%: Tarjeta glass diminuta con "Pagas hoy"
          Expanded(
            flex: 35,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: NesoColors.surface.withOpacity(0.62),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.16),
                      width: 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Pagas hoy',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: NesoColors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isAvailable
                            ? 'REF. ${displayAmount.toStringAsFixed(2)}'
                            : 'AGOTADO',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isAvailable
                              ? NesoColors.textLight
                              : Colors.redAccent,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // 65%: Botón "SOLICITAR EQUIPO" glass con degradado luminoso e ícono
          Expanded(
            flex: 65,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: isAvailable
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              NesoColors.primary.withOpacity(0.72),
                              NesoColors.primary.withOpacity(0.38),
                            ],
                          )
                        : null,
                    color: isAvailable
                        ? null
                        : Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isAvailable
                          ? NesoColors.primary.withOpacity(0.85)
                          : Colors.white.withOpacity(0.12),
                      width: 1.3,
                    ),
                    boxShadow: isAvailable
                        ? [
                            BoxShadow(
                              color: NesoColors.primary.withOpacity(0.24),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ]
                        : null,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: isAvailable ? onPressed : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                isAvailable ? 'SOLICITAR EQUIPO' : 'AGOTADO',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isAvailable
                                      ? Colors.white
                                      : NesoColors.textMuted,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            if (isAvailable) ...[
                              const SizedBox(width: 8),
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                            ],
                          ],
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
    );
  }
}
