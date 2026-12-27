import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class NesoInvoicePdfService {
  static const PdfColor _accentColor = PdfColor.fromInt(0xFFF88802);
  static const PdfColor _darkHeader = PdfColor.fromInt(0xFF141414);
  static const PdfColor _surfaceSoft = PdfColor.fromInt(0xFFF8F9FA);
  static const PdfColor _borderGrey = PdfColor.fromInt(0xFFE0E0E0);
  static const PdfColor _textMuted = PdfColor.fromInt(0xFF666666);
  static const PdfColor _lightAccentBg = PdfColor.fromInt(0xFFFFF4E6);
  static const PdfColor _paidBg = PdfColor.fromInt(0xFFE8F5E9);
  static const PdfColor _paidText = PdfColor.fromInt(0xFF1B5E20);

  static const String _logoAssetPath = 'assets/icon/Compras_NESO_logo_black.png';

  static String _sanitizePdfText(String input) {
    const map = {
      '•': '-',
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'Á': 'A',
      'É': 'E',
      'Í': 'I',
      'Ó': 'O',
      'Ú': 'U',
      'ñ': 'n',
      'Ñ': 'N',
      'ü': 'u',
      'Ü': 'U',
      '—': '-',
      '–': '-',
      '“': '"',
      '”': '"',
      '‘': "'",
      '’': "'",
    };
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(map[ch] ?? (rune <= 127 ? ch : ' '));
    }
    return buffer.toString();
  }

  static String _formatDate(dynamic rawDate) {
    if (rawDate is Timestamp) {
      final dt = rawDate.toDate();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    }
    if (rawDate is DateTime) {
      return '${rawDate.day.toString().padLeft(2, '0')}/${rawDate.month.toString().padLeft(2, '0')}/${rawDate.year}';
    }
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
  }

  static double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? fallback;
  }

  static Future<pw.MemoryImage?> _loadLogoImage() async {
    try {
      final data = await rootBundle.load(_logoAssetPath);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static Future<void> downloadInvoicePdf({
    required BuildContext context,
    required Map<String, dynamic> contractData,
    required String orderId,
    List installmentsList = const [],
  }) async {
    try {
      final uid = (contractData['userId'] ?? '').toString();
      var userData = <String, dynamic>{};

      if (uid.isNotEmpty) {
        final userSnap =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final rawUser = userSnap.data();
        if (rawUser != null) {
          userData = Map<String, dynamic>.from(rawUser);
        }
      }

      final rawAddress = userData['address'];
      var addressMap = <String, dynamic>{};
      if (rawAddress != null && rawAddress is Map) {
        addressMap = Map<String, dynamic>.from(rawAddress);
      }

      final fullNameParts = [
        userData['firstName'],
        userData['secondName'],
        userData['firstLastName'],
        userData['secondLastName'],
      ].where((e) => e != null && e.toString().trim().isNotEmpty).join(' ');

      final fallbackClientName =
          (contractData['clientName'] ?? 'Cliente NESO').toString();
      final clientName = _sanitizePdfText(
        fullNameParts.isNotEmpty ? fullNameParts : fallbackClientName,
      );

      final docType = (userData['docType'] ?? 'V').toString();
      final docNumber = (userData['docNumber'] ?? '').toString();
      final docText = _sanitizePdfText(
        docNumber.isNotEmpty ? '$docType-$docNumber' : 'No especificado',
      );

      final phoneText = _sanitizePdfText(
        (userData['whatsapp'] ??
                userData['phoneNumber'] ??
                contractData['clientEmail'] ??
                'No especificado')
            .toString(),
      );

      final city = (addressMap['city'] ?? '').toString();
      final state = (addressMap['state'] ?? '').toString();
      final locationText = _sanitizePdfText(
        [city, state].where((e) => e.trim().isNotEmpty).join(', '),
      );

      final street = (addressMap['street'] ?? '').toString();
      final municipality = (addressMap['municipality'] ?? '').toString();
      final addressText = _sanitizePdfText(
        [street, municipality].where((e) => e.trim().isNotEmpty).join(' - '),
      );

      final installments = (contractData['installments'] is num)
          ? (contractData['installments'] as num).toInt()
          : int.tryParse((contractData['installments'] ?? '0').toString()) ?? 0;

      final totalUSD = _toDouble(
        contractData['totalPriceUSD'] ?? contractData['amountUSD'],
      );
      final paidUSD = _toDouble(contractData['amountUSD'], totalUSD);
      final bcvRate = _toDouble(contractData['bcvRate'], 1.0);
      final totalVES = _toDouble(
        contractData['amountVES'],
        paidUSD * bcvRate,
      );

      final shortId = orderId.length > 6
          ? orderId.substring(0, 6).toUpperCase()
          : orderId.toUpperCase();
      final controlNumber = _sanitizePdfText('NESO-2026-$shortId');
      final issueDate = _sanitizePdfText(_formatDate(contractData['createdAt']));

      final productName =
          (contractData['productName'] ?? 'Producto / Servicio NESO').toString();
      final variantLabel = (contractData['variantLabel'] ?? '').toString();
      final itemDescription = _sanitizePdfText(
        ProductTitleFormatter.formatModelAndVariant(
          productName,
          variantLabel,
          separator: '-',
        ),
      );

      final paymentMethod = _sanitizePdfText(
        (contractData['paymentMethod'] ?? 'No especificado').toString(),
      );
      final reference = _sanitizePdfText(
        (contractData['reference'] ?? 'Sin referencia').toString(),
      );

      final logoImage = await _loadLogoImage();

      final normalizedInstallments = <Map<String, dynamic>>[];
      for (final rawItem in installmentsList) {
        if (rawItem is! Map) continue;
        final item = Map<String, dynamic>.from(rawItem);
        final idx = (item['installmentIndex'] is num)
            ? (item['installmentIndex'] as num).toInt()
            : 999;
        normalizedInstallments.add({...item, '_idx': idx});
      }
      normalizedInstallments.sort(
        (a, b) => (a['_idx'] as int).compareTo(b['_idx'] as int),
      );

      final installmentRows = <List<String>>[];
      for (final item in normalizedInstallments) {
        final cuotLabel = _sanitizePdfText(
          (item['title'] ?? item['label'] ?? 'Cuota').toString(),
        );
        final cuotDate = _sanitizePdfText(
          (item['dateFormatted'] ?? _formatDate(item['dueDate'])).toString(),
        );
        final amt = _toDouble(item['amount']);
        final amtVes = amt * bcvRate;
        final isPaid = (item['status'] ?? 'pending').toString() == 'paid';
        final status = _sanitizePdfText(
          isPaid ? 'Pagado ($paymentMethod / Ref: $reference)' : 'Pendiente',
        );

        installmentRows.add([
          cuotLabel,
          cuotDate,
          '\$${amt.toStringAsFixed(2)}',
          'Bs. ${amtVes.toStringAsFixed(2)}',
          status,
        ]);
      }

      if (installmentRows.isEmpty && installments > 0) {
        installmentRows.add([
          'Pago Inicial',
          issueDate,
          '\$${paidUSD.toStringAsFixed(2)}',
          'Bs. ${totalVES.toStringAsFixed(2)}',
          _sanitizePdfText('$paymentMethod / Ref: $reference'),
        ]);
      }

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(24),
          footer: (pw.Context ctx) => pw.Container(
            padding: const pw.EdgeInsets.only(top: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: _borderGrey, width: 0.6)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Compras NESO - Tecnologia & Servicios Digitales | RIF: V-30707210-2',
                  style: const pw.TextStyle(fontSize: 7.5, color: _textMuted),
                ),
                pw.Text(
                  'Pag. ${ctx.pageNumber} de ${ctx.pagesCount}',
                  style: const pw.TextStyle(fontSize: 7.5, color: _textMuted),
                ),
              ],
            ),
          ),
          build: (pw.Context ctx) {
            return [
              // Encabezado ejecutivo con logo oficial
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: _darkHeader,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (logoImage != null)
                          pw.Container(
                            width: 58,
                            height: 58,
                            padding: const pw.EdgeInsets.all(6),
                            margin: const pw.EdgeInsets.only(right: 12),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.white,
                              borderRadius: pw.BorderRadius.circular(10),
                              border: pw.Border.all(color: _accentColor, width: 1.5),
                            ),
                            child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                          ),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'COMPRAS NESO',
                              style: pw.TextStyle(
                                color: _accentColor,
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              'Tecnologia & Servicios Digitales',
                              style: const pw.TextStyle(
                                color: PdfColors.white,
                                fontSize: 9.5,
                              ),
                            ),
                            pw.SizedBox(height: 3),
                            pw.Text(
                              'Titular: Daniel Eduardo Martinez Brito | RIF: V-30707210-2',
                              style: const pw.TextStyle(
                                color: PdfColors.grey300,
                                fontSize: 8,
                              ),
                            ),
                            pw.Text(
                              'La Asuncion, Nueva Esparta, Venezuela | Tel: (0424) 8035200',
                              style: const pw.TextStyle(
                                color: PdfColors.grey300,
                                fontSize: 8,
                              ),
                            ),
                            pw.Text(
                              'Correo: clientesneso@gmail.com',
                              style: const pw.TextStyle(
                                color: PdfColors.grey300,
                                fontSize: 8,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: _accentColor,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            'FACTURA / COMPROBANTE',
                            style: pw.TextStyle(
                              color: PdfColors.black,
                              fontSize: 8.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'N Control: $controlNumber',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Emision: $issueDate',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 8.5,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          installments > 0
                              ? 'Plan: Financiamiento ($installments cuotas)'
                              : 'Plan: Contado',
                          style: pw.TextStyle(
                            color: _accentColor,
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // 1. Datos del cliente
              _pdfSectionTitle('1. DATOS DEL CLIENTE'),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: _surfaceSoft,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: _borderGrey, width: 0.7),
                ),
                child: pw.Column(
                  children: [
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: _pdfField('Nombre / Razon Social', clientName),
                        ),
                        pw.Expanded(
                          child: _pdfField('C.I. / RIF', docText),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: _pdfField('Telefono / WhatsApp', phoneText),
                        ),
                        pw.Expanded(
                          child: _pdfField(
                            'Ciudad / Estado',
                            locationText.isNotEmpty
                                ? locationText
                                : 'No especificado',
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    _pdfField(
                      'Direccion de Entrega',
                      addressText.isNotEmpty ? addressText : 'No especificada',
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // 2. Detalle del producto / servicio
              _pdfSectionTitle('2. DETALLE DE OPERACION'),
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(color: _borderGrey, width: 0.7),
                headerDecoration: const pw.BoxDecoration(color: _darkHeader),
                headerStyle: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: const pw.TextStyle(fontSize: 8.5),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                headers: const [
                  'Cant.',
                  'Descripcion',
                  'Metodo / Ref.',
                  'Total USD',
                ],
                data: [
                  [
                    '1',
                    itemDescription,
                    '$paymentMethod\nRef: $reference',
                    '\$${totalUSD.toStringAsFixed(2)}',
                  ],
                ],
              ),
              pw.SizedBox(height: 8),

              // Totales
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: 240,
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: _paidBg,
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'ESTADO DE VERIFICACION',
                          style: pw.TextStyle(
                            color: _paidText,
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Comprobante emitido por Compras NESO. Tasa BCV referencial: Bs. ${bcvRate.toStringAsFixed(2)}.',
                          style: const pw.TextStyle(
                            color: _paidText,
                            fontSize: 7.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    width: 240,
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: _surfaceSoft,
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(color: _borderGrey, width: 0.7),
                    ),
                    child: pw.Column(
                      children: [
                        _pdfTotalLine(
                          'Subtotal USD:',
                          '\$${totalUSD.toStringAsFixed(2)}',
                        ),
                        _pdfTotalLine('Descuento / Ajuste:', '\$0.00'),
                        pw.Divider(color: _borderGrey, height: 8),
                        _pdfTotalLine(
                          'TOTAL OPERACION (USD):',
                          '\$${totalUSD.toStringAsFixed(2)}',
                          bold: true,
                        ),
                        if (totalVES > 0)
                          _pdfTotalLine(
                            'EQUIVALENTE BS (BCV):',
                            'Bs. ${totalVES.toStringAsFixed(2)}',
                            bold: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),

              // 3. Cronograma / historial de cuotas
              if (installmentRows.isNotEmpty) ...[
                _pdfSectionTitle(
                  '3. CRONOGRAMA Y ABONOS (PLAN $installments CUOTAS)',
                ),
                pw.TableHelper.fromTextArray(
                  border: pw.TableBorder.all(color: _borderGrey, width: 0.7),
                  headerDecoration: const pw.BoxDecoration(color: _darkHeader),
                  headerStyle: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  headers: const [
                    'Cuota',
                    'Fecha',
                    'Monto USD',
                    'Monto Bs',
                    'Estado / Referencia',
                  ],
                  data: installmentRows,
                ),
                pw.SizedBox(height: 14),
              ],

              // 4. Conformidad y firmas
              _pdfSectionTitle('4. CONFORMIDAD Y FIRMAS'),
              pw.SizedBox(height: 18),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(height: 1, color: PdfColors.black),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Compras NESO - Firma Autorizada',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Daniel Eduardo Martinez Brito',
                          style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 28),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(height: 1, color: PdfColors.black),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Recibido Conforme (Cliente)',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Firma y C.I. al momento de entrega',
                          style: const pw.TextStyle(fontSize: 8, color: _textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      final fileName = '$controlNumber.pdf';

      await Printing.sharePdf(bytes: bytes, filename: fileName);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Factura PDF "$fileName" lista para descargar.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo generar el PDF de la factura: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  static pw.Widget _pdfSectionTitle(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      margin: const pw.EdgeInsets.only(bottom: 6),
      decoration: pw.BoxDecoration(
        color: _lightAccentBg,
        borderRadius: pw.BorderRadius.circular(4),
        border: const pw.Border(left: pw.BorderSide(color: _accentColor, width: 3.5)),
      ),
      child: pw.Text(
        _sanitizePdfText(title),
        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _pdfField(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          _sanitizePdfText(label),
          style: const pw.TextStyle(fontSize: 7.5, color: _textMuted),
        ),
        pw.Text(
          _sanitizePdfText(value),
          style: pw.TextStyle(fontSize: 8.8, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static pw.Widget _pdfTotalLine(
    String label,
    String value, {
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _sanitizePdfText(label),
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            _sanitizePdfText(value),
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
