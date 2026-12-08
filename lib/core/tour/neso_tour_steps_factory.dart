import 'package:flutter/material.dart';
import 'neso_tour_keys.dart';
import 'neso_tour_step.dart';

class NesoTourStepsFactory {
  NesoTourStepsFactory._();

  static List<NesoTourStep> buildDefaultSteps(NesoTourKeys keys) {
    return [
      NesoTourStep(
        id: 'profile',
        badge: 'Tu Cuenta',
        title: 'Perfil',
        description:
            'Desde aquí accedes a tu perfil para revisar tus datos personales, fiscales y gestionar tu cuenta en Compras NESO.',
        targetKey: keys.profileHeader,
        tabIndex: 0,
        icon: Icons.person_rounded,
        highlightPadding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 2,
        ),
        borderRadius: 20,
        audioAssetPath: 'audio/audio_step_1.mp3',
      ),
      NesoTourStep(
        id: 'contracts_invoices',
        badge: 'Documentos',
        title: 'Contratos y Facturas',
        description:
            'Aquí tienes tus contratos y movimientos. Entra para consultar y descargar tus contratos y facturas cuando lo necesites.',
        targetKey: keys.contractsAndTxRow,
        tabIndex: 0,
        icon: Icons.description_rounded,
        highlightPadding: const EdgeInsets.symmetric(
          horizontal: 2,
          vertical: 2,
        ),
        borderRadius: 16,
        audioAssetPath: 'audio/audio_step_2.mp3',
      ),
      NesoTourStep(
        id: 'game_accounts',
        badge: 'Seguridad Biométrica',
        title: 'Cuentas de Videojuegos',
        description:
            'Para recargar juegos te recomendamos agregar primero la cuenta del juego al que vas a recargar. Tus cuentas están protegidas bajo acceso biométrico.',
        targetKey: keys.gamingAccountsAction,
        tabIndex: 0,
        icon: Icons.fingerprint_rounded,
        highlightPadding: EdgeInsets.zero,
        borderRadius: 14,
        audioAssetPath: 'audio/audio_step_3.mp3',
      ),
      NesoTourStep(
        id: 'payment_methods',
        badge: 'Pagos y Reembolsos',
        title: 'Métodos de Pago y Cobro',
        description:
            'Registra tus métodos de pago y cobro para facilitar devoluciones y agilizar la comprobación de tus pagos.',
        targetKey: keys.paymentMethodsAction,
        tabIndex: 0,
        icon: Icons.account_balance_rounded,
        highlightPadding: EdgeInsets.zero,
        borderRadius: 14,
        audioAssetPath: 'audio/audio_step_4.mp3',
      ),
      NesoTourStep(
        id: 'shipping_addresses',
        badge: 'Requisito de Compra',
        title: 'Direcciones de Envío',
        description:
            'Para comprar un dispositivo es necesario añadir primero una dirección de envío (agencias Zoom o entregas puerta a puerta).',
        targetKey: keys.shippingAddressesAction,
        tabIndex: 0,
        icon: Icons.local_shipping_rounded,
        highlightPadding: EdgeInsets.zero,
        borderRadius: 14,
        audioAssetPath: 'audio/audio_step_5.mp3',
      ),
      NesoTourStep(
        id: 'support',
        badge: 'Atención Directa',
        title: 'Soporte NESO',
        description:
            'Con este último acceso contactas directamente con nuestro equipo de soporte para abrir tickets y resolver cualquier duda.',
        targetKey: keys.supportAction,
        tabIndex: 0,
        icon: Icons.support_agent_rounded,
        highlightPadding: EdgeInsets.zero,
        borderRadius: 14,
        audioAssetPath: 'audio/audio_step_6.mp3',
      ),
      NesoTourStep(
        id: 'recharges_screen',
        badge: 'Recargas al Instante',
        title: 'Pantalla de Recargas',
        description:
            'Aquí ves la tasa oficial BCV del día, filtras por categoría y eliges el videojuego o tarjeta regalo que deseas recargar.',
        targetKey: keys.rechargesOverview,
        tabIndex: 1,
        icon: Icons.bolt_rounded,
        highlightPadding: const EdgeInsets.symmetric(
          horizontal: -8,
          vertical: 4,
        ),
        borderRadius: 18,
        audioAssetPath: 'audio/audio_step_7.mp3',
      ),
      NesoTourStep(
        id: 'catalog_screen',
        badge: 'Tienda NESO',
        title: 'Pantalla de Catálogo',
        description:
            'Explora equipos por categoría, marca o rango de referencia, revisando precios al contado y en cuotas.',
        targetKey: keys.catalogOverview,
        tabIndex: 2,
        icon: Icons.grid_view_rounded,
        highlightPadding: const EdgeInsets.symmetric(
          horizontal: -8,
          vertical: 4,
        ),
        borderRadius: 18,
        audioAssetPath: 'audio/audio_step_8.mp3',
      ),
      NesoTourStep(
        id: 'catalog_compare',
        badge: 'Modo VS',
        title: 'Cómo Comparar Equipos',
        description:
            'Haz una pulsación larga (mantén presionado) sobre el equipo que quieras comparar, selecciona un segundo equipo de la misma forma y pulsa Comparar para ver precios, cuotas y benchmarks cara a cara.',
        targetKey: keys.firstCatalogCard,
        tabIndex: 2,
        gestureHint: NesoTourGestureHint.longPress,
        icon: Icons.compare_arrows_rounded,
        highlightPadding: const EdgeInsets.all(2),
        borderRadius: 16,
        audioAssetPath: 'audio/audio_step_9.mp3',
      ),
    ];
  }
}
