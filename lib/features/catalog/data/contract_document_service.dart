import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/features/catalog/data/payment_schedule_helper.dart';
import 'package:comprasneso/features/catalog/data/product_grouper_service.dart';

class ContractDocumentService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String _dedupeSegments(String raw) {
    final parts = raw
        .split('•')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final unique = <String>[];
    for (final p in parts) {
      if (!unique.any((u) => u.toLowerCase() == p.toLowerCase())) {
        unique.add(p);
      }
    }
    return unique.join(' • ');
  }

  static String generalizedProductName(Product product) {
    final base = ProductGrouperService.extractBaseName(product.name).trim();
    final clean = base.isNotEmpty ? base : product.name.trim();
    return _dedupeSegments(clean);
  }

  static String formattedProductTitle(Product product, String variantLabel) {
    final base = generalizedProductName(product);
    final cleanVariant = _dedupeSegments(variantLabel.trim());
    if (cleanVariant.isEmpty || cleanVariant.toLowerCase() == 'estándar') {
      return base;
    }
    final baseLower = base.toLowerCase();
    final varLower = cleanVariant.toLowerCase();
    if (baseLower == varLower || baseLower.contains(varLower)) {
      return base;
    }
    return '$base • $cleanVariant';
  }

  static Future loadClientFields() async {
    final user = _auth.currentUser;
    var clientName = '';
    var cedula = '';
    var address = '';
    var phone = '';
    var email = user?.email ?? '';

    if (user != null) {
      final snap = await _firestore.collection('users').doc(user.uid).get();
      final rawData = snap.data();
      if (rawData != null) {
        final data = Map<String, dynamic>.from(rawData);

        final nameParts = [
          data['firstName'],
          data['secondName'],
          data['firstLastName'],
          data['secondLastName'],
        ]
            .where((part) => part != null && part.toString().trim().isNotEmpty)
            .toList();
        clientName = nameParts.join(' ').trim();

        final docType = (data['docType'] ?? 'V').toString().trim();
        final docNumber = (data['docNumber'] ?? '').toString().trim();
        if (docNumber.isNotEmpty) {
          cedula = '$docType-$docNumber';
        }

        final rawAddress = data['address'];
        if (rawAddress != null && rawAddress is Map) {
          final addr = Map<String, dynamic>.from(rawAddress);
          final addrParts = [
            addr['street'],
            addr['municipality'],
            addr['city'],
            addr['state'],
          ]
              .where(
                  (part) => part != null && part.toString().trim().isNotEmpty)
              .toList();
          address = addrParts.join(', ').trim();
        }

        final whatsapp = (data['whatsapp'] ?? '').toString().trim();
        final phoneNumber = (data['phoneNumber'] ?? '').toString().trim();
        phone = whatsapp.isNotEmpty ? whatsapp : phoneNumber;

        final userEmail = (data['email'] ?? '').toString().trim();
        if (userEmail.isNotEmpty) {
          email = userEmail;
        }
      }
    }

    return {
      'name': clientName.isNotEmpty ? clientName : '________________________',
      'cedula': cedula.isNotEmpty ? cedula : '____________',
      'address': address.isNotEmpty ? address : '________________________',
      'phone': phone.isNotEmpty ? phone : '____________',
      'email': email.isNotEmpty ? email : '________________________',
    };
  }

  static String buildContractText({
    required Product product,
    required String variantLabel,
    required int installments,
    required double installmentAmount,
    required double bcvRate,
    required String paymentFrequency,
    required Map clientFields,
  }) {
    final baseProduct = generalizedProductName(product);
    final cleanVariant = variantLabel.trim().isNotEmpty
        ? _dedupeSegments(variantLabel.trim())
        : 'Estándar';
    final totalUSD = product.priceUSD;
    final unitInstallmentUSD = installments > 0
        ? (installmentAmount > 0 ? installmentAmount : totalUSD / installments)
        : totalUSD;

    final isQuincenal = paymentFrequency.toLowerCase().contains('quinc');
    final freqCheck = isQuincenal
        ? '[X] Quincenal / [ ] Mensual'
        : '[ ] Quincenal / [X] Mensual';

    final clientName =
        (clientFields['name'] ?? '________________________').toString();
    final cedula = (clientFields['cedula'] ?? '____________').toString();
    final address =
        (clientFields['address'] ?? '________________________').toString();
    final phone = (clientFields['phone'] ?? '____________').toString();
    final email =
        (clientFields['email'] ?? '________________________').toString();

    final now = DateTime.now();
    const monthsEs = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    final dayStr = now.day.toString().padLeft(2, '0');
    final monthStr = monthsEs[now.month - 1];
    final yearStr = now.year.toString();

    final schedule = installments > 0
        ? PaymentScheduleHelper.buildSchedule(
            totalPrice: totalUSD,
            installments: installments,
            frequency: paymentFrequency,
          )
        : [];

    final scheduleBuffer = StringBuffer();
    if (schedule.isEmpty) {
      scheduleBuffer.writeln(
        '01 | $dayStr/$monthStr/$yearStr | \$${totalUSD.toStringAsFixed(2)} (Bs. ${(totalUSD * bcvRate).toStringAsFixed(2)}) | Pendiente',
      );
    } else {
      for (var i = 0; i < schedule.length; i++) {
        final item = schedule[i];
        final quotaNum = (i + 1).toString().padLeft(2, '0');
        final dateText = PaymentScheduleHelper.formatShortDate(item.date);
        final usdText = '\$${item.amount.toStringAsFixed(2)}';
        final vesText = 'Bs. ${(item.amount * bcvRate).toStringAsFixed(2)}';
        final statusText = item.isToday ? 'Pago Inicial (Hoy)' : 'Pendiente';
        scheduleBuffer.writeln(
            '$quotaNum | $dateText | $usdText ($vesText) | $statusText');
      }
    }

    return '''
CONTRATO DE ADHESIÓN Y FINANCIAMIENTO POR APARTADO (NESO)

Conste por el presente documento el Contrato de Financiamiento por Apartado e Importación bajo Demanda, celebrado entre las partes que a continuación se identifican:

DE UNA PARTE:
DANIEL EDUARDO MARTÍNEZ BRITO, venezolano, mayor de edad, titular de la Cédula de Identidad V-30.707.210, actuando en nombre y representación de la firma comercial "NESO", con domicilio fiscal ubicado en el Estado Nueva Esparta, Municipio Arismendi, La Asunción, Calle Santa Isabel, Sector La Poza, Código Postal 6311; en lo sucesivo denominado "LA EMPRESA".

DE OTRA PARTE:
El (La) ciudadano(a) $clientName, mayor de edad, titular de la Cédula de Identidad $cedula, domiciliado(a) en $address, teléfono $phone, correo electrónico $email, en lo sucesivo denominado "EL CLIENTE".

Ambas partes convienen libre y voluntariamente en celebrar el presente contrato sujeto a las siguientes cláusulas:

CLÁUSULAS

PRIMERA: OBJETO DEL CONTRATO
LA EMPRESA se compromete a gestionar, adquirir, inspeccionar e importar desde origen (Estados Unidos/Miami) hacia la República Bolivariana de Venezuela, el siguiente bien electrónico:
• Producto / Modelo: $baseProduct
• Capacidad / Especificaciones: $cleanVariant
• Monto Total Acordado: \$${totalUSD.toStringAsFixed(2)} USD

SEGUNDA: PLAN DE FINANCIAMIENTO Y CUOTAS
EL CLIENTE opta por un plan de financiamiento compuesto por un total de $installments cuotas, con un plazo de $paymentFrequency frecuencia $freqCheck.
1. Valor de la Cuota: \$${unitInstallmentUSD.toStringAsFixed(2)} USD por cuota (Tasa referencial BCV: Bs. ${bcvRate.toStringAsFixed(2)}).
2. Métodos de Pago: Los pagos en moneda nacional (VES) se calcularán estrictamente a la tasa oficial del Banco Central de Venezuela (BCV) vigente el día exacto de la transacción. Pagos en divisas (USD/EUR) en efectivo o medios digitales (Binance/USDT/Stablecoins) deberán ser acordados previamente entre las partes.

TERCERA: PRÓRROGA Y RESCISIÓN POR INCUMPLIMIENTO
Las fechas de pago quedan fijadas en la Tabla de Control de Pagos anexa.
• Prórroga: EL CLIENTE dispondrá de un margen de hasta cinco (05) días hábiles más cuarenta y ocho (48) horas continuas de prórroga tras la fecha pautada para ejecutar su pago.
• Rescisión Unilateral: Transcurrido dicho plazo sin recibir el pago correspondiente, el contrato se considerará automáticamente rescindido por incumplimiento del CLIENTE.

CUARTA: POLÍTICA DE IMPORTACIÓN Y PEDIDO (80%)
LA EMPRESA procederá a realizar la orden de compra, revisión técnica e importación del producto una vez que EL CLIENTE haya alcanzado acumulativamente el ochenta por ciento (80%) del monto total del producto.
El veinte por ciento (20%) restante será cancelado por EL CLIENTE según el cronograma acordado, sirviendo el tiempo de envío/tránsito como margen logístico para la llegada del equipo.

QUINTA: POLÍTICAS Y PORCENTAJES DE REEMBOLSO / PENALIZACIÓN
En caso de rescisión unilateral del contrato por parte del CLIENTE o por incumplimiento de cuotas:
1. Rescisión ANTES de alcanzar el 80% de abonado: Se reembolsará el 100% del dinero abonado, deduciendo únicamente un quince por ciento (15%) por concepto de gestión y gastos administrativos.
2. Rescisión DESPUÉS de alcanzado el 80% (Producto Comprado/En Flete): Debido a que la unidad ya ha sido pagada en el exterior, asegurada, procesada y fletada, se deducirá un treinta por ciento (30%) del valor total del contrato por penalización, fletes y gestión operativa.
3. Plazo de Devolución: Los reembolsos resultantes se procesarán en un lapso de quince (15) a treinta (30) días hábiles, o en su defecto, una vez que el producto importado sea comercializado a un tercero.

SEXTA: ENTREGA Y ENVÍO DEL PRODUCTO
Una vez cancelado el cien por ciento (100%) del valor total, LA EMPRESA entregará el equipo totalmente operativo e inspeccionado. Los envíos nacionales se realizarán mediante ZOOM bajo la modalidad Cobro en Destino (C.O.D.), permitiendo al CLIENTE seleccionar retiro en oficina o envío puerta a puerta.

SÉPTIMA: GARANTÍA LIMITADA
LA EMPRESA otorga una garantía de treinta (30) días continuos a partir de la recepción del producto por parte del CLIENTE, cubriendo exclusivamente defectos de fábrica.
• Exclusiones de Garantía: La garantía queda automáticamente anulada si el equipo presenta golpes, rayones, entrada de agua, polvo, evidencias de caídas, mal uso del sistema operativo o falta de sus accesorios originales/factura de entrega.

Aceptado en conformidad por ambas partes mediante firma digital/electrónica en la ciudad de La Asunción a los $dayStr días del mes $monthStr del transcurrente año ($yearStr).

LA EMPRESA (NESO)
Daniel E. Martínez B. | V-30.707.210

EL CLIENTE
Nombre: $clientName
C.I.: $cedula

ANEXO: TABLA DE CONTROL DE PAGOS Y ABONOS ($installments CUOTAS)
N° Cuota | Fecha Pautada | Monto (\$ / Bs. BCV) | Estado
${scheduleBuffer.toString().trim()}

Firma de Recepción / Conformidad Final del Cliente al Recibir el Producto: ________________________
''';
  }
}
