import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class NesoInvoicePdfService {
  static const PdfColor _accentColor = PdfColor.fromInt(0xFFF88802);
  static const PdfColor _darkHeader = PdfColor.fromInt(0xFF181818);
  static const PdfColor _borderGrey = PdfColor.fromInt(0xFFCCCCCC);
  static const PdfColor _lightRow = PdfColor.fromInt(0xFFF7F7F7);
  static const PdfColor _lightAccentBg = PdfColor.fromInt(0xFFFFF4E6);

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

      final installmentRows = [];
      for (final rawItem in installmentsList) {
        if (rawItem is! Map) continue;
        final item = Map<String, dynamic>.from(rawItem);
        final cuotLabel = _sanitizePdfText(
          (item['title'] ?? item['label'] ?? 'Cuota').toString(),
        );
        final cuotDate = _sanitizePdfText(
          (item['dateFormatted'] ?? _formatDate(item['dueDate'])).toString(),
        );
        final amt = _toDouble(item['amount']);
        final amtVes = amt * bcvRate;
        final status = _sanitizePdfText(
          (item['status'] ?? 'pending').toString() == 'paid'
              ? '$paymentMethod / Ref: $reference'
              : 'Pendiente',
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

      final typedInstallmentRows = installmentRows
          .whereType<List>()
          .map(
            (row) => row.map((cell) => _sanitizePdfText(cell.toString())).toList(),
          )
          .toList();

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(24),
          build: (pw.Context ctx) {
            return [
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: _darkHeader,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'NESO',
                          style: pw.TextStyle(
                            color: _accentColor,
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Tecnologia & Servicios Digitales',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 10,
                          ),
                        ),
                        pw.Text(
                          'Titular: Daniel Eduardo Martinez Brito | RIF: V-30707210-2',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 8.5,
                          ),
                        ),
                        pw.Text(
                          'La Asuncion, Nueva Esparta, Venezuela | Tel: (0424) 8035200',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 8.5,
                          ),
                        ),
                        pw.Text(
                          'Correo: clientesneso@gmail.com',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 8.5,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'COMPROBANTE DE FACTURA',
                          style: pw.TextStyle(
                            color: _accentColor,
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'N Control: $controlNumber',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 9,
                          ),
                        ),
                        pw.Text(
                          'Fecha de Emision: $issueDate',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 9,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          installments > 0
                              ? 'Modalidad: [X] Financiamiento ($installments cuotas)'
                              : 'Modalidad: [X] Contado',
                          style: pw.TextStyle(
                            color: _accentColor,
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),
              _pdfSectionTitle('1. DATOS DEL CLIENTE'),
              pw.Table(
                border: pw.TableBorder.all(color: _borderGrey, width: 0.7),
                children: [
                  _pdfInfoRow(
                    'Nombre / Razon Social: $clientName',
                    'C.I. / RIF: $docText',
                  ),
                  _pdfInfoRow(
                    'Telefono / WhatsApp: $phoneText',
                    'Ciudad / Estado: ${locationText.isNotEmpty ? locationText : "No especificado"}',
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          'Direccion de Entrega: ${addressText.isNotEmpty ? addressText : "No especificada"}',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 14),
              _pdfSectionTitle('2. DETALLE DE PRODUCTOS / SERVICIOS DIGITALES'),
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(color: _borderGrey, width: 0.7),
                headerDecoration: const pw.BoxDecoration(color: _lightRow),
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: const pw.TextStyle(fontSize: 9),
                headers: const [
                  'Cant.',
                  'Descripcion del Producto / Servicio Digital',
                  'Precio Unitario (\$)',
                  'Total USD (\$)',
                ],
                data: [
                  [
                    '1',
                    itemDescription,
                    '\$${totalUSD.toStringAsFixed(2)}',
                    '\$${totalUSD.toStringAsFixed(2)}',
                  ],
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Container(
                  width: 240,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: _borderGrey, width: 0.7),
                  ),
                  child: pw.Column(
                    children: [
                      _pdfTotalLine(
                        'Subtotal USD:',
                        '\$${totalUSD.toStringAsFixed(2)}',
                      ),
                      _pdfTotalLine('Descuento / Ajuste:', '\$0.00'),
                      _pdfTotalLine(
                        'TOTAL OPERACION (USD):',
                        '\$${totalUSD.toStringAsFixed(2)}',
                        bold: true,
                      ),
                      _pdfTotalLine(
                        'TOTAL PAGADO EN BS (BCV):',
                        'Bs. ${totalVES.toStringAsFixed(2)}',
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(height: 14),
              if (typedInstallmentRows.isNotEmpty) ...[
                _pdfSectionTitle(
                  '3. HISTORIAL DE ABONOS Y CUOTAS (PLAN $installments CUOTAS)',
                ),
                pw.Text(
                  'Registro detallado de abonos realizados previa entrega del equipo al completar el 100% del costo acordado:',
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.TableHelper.fromTextArray(
                  border: pw.TableBorder.all(color: _borderGrey, width: 0.7),
                  headerDecoration: const pw.BoxDecoration(color: _lightRow),
                  headerStyle: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8.5),
                  headers: const [
                    'N Cuota',
                    'Fecha de Abono',
                    'Monto Abonado (\$)',
                    'Monto en Bs (BCV)',
                    'Metodo / Ref.',
                  ],
                  data: typedInstallmentRows,
                ),
                pw.SizedBox(height: 14),
              ],
              _pdfSectionTitle('4. CONFORMIDAD Y FIRMAS'),
              pw.SizedBox(height: 18),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(height: 1, color: PdfColors.black),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'NESO - Firma Autorizada',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Daniel Eduardo Martinez Brito',
                          style: const pw.TextStyle(fontSize: 8.5),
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
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Firma y C.I. al momento de entrega',
                          style: const pw.TextStyle(fontSize: 8.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Center(
                child: pw.Text(
                  'NESO - Tecnologia & Servicios Digitales | Documento emitido segun contrato.',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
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
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      margin: const pw.EdgeInsets.only(bottom: 6),
      decoration: pw.BoxDecoration(
        color: _lightAccentBg,
        border: pw.Border(left: pw.BorderSide(color: _accentColor, width: 3)),
      ),
      child: pw.Text(
        _sanitizePdfText(title),
        style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.TableRow _pdfInfoRow(String leftText, String rightText) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            _sanitizePdfText(leftText),
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(6),
          child: pw.Text(
            _sanitizePdfText(rightText),
            style: const pw.TextStyle(fontSize: 9),
          ),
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