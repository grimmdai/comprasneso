import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class NesoInvoicePdfService {
  static const PdfColor _brandOrange = PdfColor.fromInt(0xFFF88802);
  static const PdfColor _inkPrimary = PdfColor.fromInt(0xFF111827);
  static const PdfColor _inkSecondary = PdfColor.fromInt(0xFF374151);
  static const PdfColor _inkMuted = PdfColor.fromInt(0xFF6B7280);
  static const PdfColor _ruleLight = PdfColor.fromInt(0xFFD1D5DB);
  static const PdfColor _tableHeadBg = PdfColor.fromInt(0xFFF3F4F6);

  static const String _logoAssetPath =
      'assets/icon/Compras_NESO_logo_black.png';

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
      return '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
    }
    if (rawDate is DateTime) {
      return '${rawDate.day.toString().padLeft(2, '0')}-${rawDate.month.toString().padLeft(2, '0')}-${rawDate.year}';
    }
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';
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
        (fullNameParts.isNotEmpty ? fullNameParts : fallbackClientName)
            .toUpperCase(),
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
        [street, municipality].where((e) => e.trim().isNotEmpty).join(', '),
      );

      final installments = (contractData['installments'] is num)
          ? (contractData['installments'] as num).toInt()
          : int.tryParse((contractData['installments'] ?? '0').toString()) ?? 0;

      final totalUSD = _toDouble(
        contractData['totalPriceUSD'] ?? contractData['amountUSD'],
      );
      final paidUSD = _toDouble(contractData['amountUSD'], totalUSD);
      final discountUSD = _toDouble(contractData['discountUSD'], 0.0);
      final bcvRate = _toDouble(contractData['bcvRate'], 0.0);
      final totalVES = _toDouble(
        contractData['amountVES'],
        bcvRate > 0 ? paidUSD * bcvRate : 0.0,
      );

      final isCurrencyContract = contractData['isUsdContract'] == true ||
          contractData['currency'] == 'USD';

      final shortId = orderId.length > 6
          ? orderId.substring(0, 6).toUpperCase()
          : orderId.toUpperCase();
      final controlNumber = _sanitizePdfText('00-$shortId-2026');
      final docNumberCode = _sanitizePdfText('NESO-$shortId');
      final issueDate = _sanitizePdfText(_formatDate(contractData['createdAt']));

      final productName =
          (contractData['productName'] ?? 'Producto / Servicio NESO').toString();
      final variantLabel = (contractData['variantLabel'] ?? '').toString();
      final itemDescription = _sanitizePdfText(
        ProductTitleFormatter.formatModelAndVariant(
          productName,
          variantLabel,
          separator: ' - ',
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
        final amtVes = bcvRate > 0 ? amt * bcvRate : 0.0;
        final isPaid = (item['status'] ?? 'pending').toString() == 'paid';

        installmentRows.add([
          cuotLabel,
          cuotDate,
          '\$${amt.toStringAsFixed(2)}',
          isCurrencyContract || bcvRate <= 0
              ? 'USD'
              : 'Bs. ${amtVes.toStringAsFixed(2)}',
          isPaid ? 'Abonada' : 'Programada',
        ]);
      }

      if (installmentRows.isEmpty && installments > 0) {
        installmentRows.add([
          'Pago Inicial',
          issueDate,
          '\$${paidUSD.toStringAsFixed(2)}',
          isCurrencyContract || bcvRate <= 0
              ? 'USD'
              : 'Bs. ${totalVES.toStringAsFixed(2)}',
          'Registrado',
        ]);
      }

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.fromLTRB(28, 24, 28, 26),
          footer: (pw.Context ctx) => pw.Container(
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _ruleLight, width: 0.7),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'COMPRAS NESO | RIF: V-30707210-2 | La Asuncion, Nueva Esparta',
                  style: const pw.TextStyle(fontSize: 7.2, color: _inkMuted),
                ),
                pw.Text(
                  'Pagina ${ctx.pageNumber} de ${ctx.pagesCount}',
                  style: const pw.TextStyle(fontSize: 7.2, color: _inkMuted),
                ),
              ],
            ),
          ),
          build: (pw.Context ctx) {
            return [
              // Cabecera blanca limpia con logo sin marco
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (logoImage != null)
                    pw.Container(
                      width: 64,
                      height: 64,
                      margin: const pw.EdgeInsets.only(right: 12),
                      child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                    ),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'COMPRAS NESO',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkPrimary,
                          ),
                        ),
                        pw.Text(
                          'RIF: V-30707210-2  |  Titular: Daniel Eduardo Martinez Brito',
                          style: const pw.TextStyle(
                            fontSize: 8,
                            color: _inkSecondary,
                          ),
                        ),
                        pw.Text(
                          'La Asuncion, Municipio Arismendi, Nueva Esparta, Venezuela',
                          style: const pw.TextStyle(
                            fontSize: 7.6,
                            color: _inkMuted,
                          ),
                        ),
                        pw.Text(
                          'Tel: (0424) 8035200  |  Correo: clientesneso@gmail.com',
                          style: const pw.TextStyle(
                            fontSize: 7.6,
                            color: _inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Container(
                    width: 175,
                    padding: const pw.EdgeInsets.only(left: 10),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        left: pw.BorderSide(color: _brandOrange, width: 2),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'FACTURA',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkPrimary,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        _metaLine('Documento:', docNumberCode),
                        _metaLine('Control:', controlNumber),
                        _metaLine('Emision:', issueDate),
                        _metaLine(
                          'Modalidad:',
                          installments > 0
                              ? 'Cuotas ($installments)'
                              : 'Contado',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Container(height: 1.2, color: _inkPrimary),
              pw.SizedBox(height: 10),

              // Datos del cliente en retícula blanca
              pw.Table(
                border: pw.TableBorder.all(color: _ruleLight, width: 0.6),
                columnWidths: const {
                  0: pw.FlexColumnWidth(1.6),
                  1: pw.FlexColumnWidth(3.4),
                  2: pw.FlexColumnWidth(1.3),
                  3: pw.FlexColumnWidth(2.7),
                },
                children: [
                  pw.TableRow(
                    children: [
                      _labelCell('Razon Social'),
                      _valueCell(clientName),
                      _labelCell('C.I. / RIF'),
                      _valueCell(docText),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _labelCell('Telefono'),
                      _valueCell(phoneText),
                      _labelCell('Ciudad / Edo.'),
                      _valueCell(
                        locationText.isNotEmpty
                            ? locationText
                            : 'No especificado',
                      ),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _labelCell('Entrega'),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4.5,
                        ),
                        child: pw.Text(
                          addressText.isNotEmpty
                              ? addressText
                              : 'No especificada',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkPrimary,
                          ),
                        ),
                      ),
                      _labelCell('Via / Ref.'),
                      _valueCell('$paymentMethod ($reference)'),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // Detalle del producto
              pw.Table(
                border: pw.TableBorder.all(color: _ruleLight, width: 0.6),
                columnWidths: const {
                  0: pw.FlexColumnWidth(0.9),
                  1: pw.FlexColumnWidth(4.5),
                  2: pw.FlexColumnWidth(1.5),
                  3: pw.FlexColumnWidth(1.4),
                  4: pw.FlexColumnWidth(1.7),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: _tableHeadBg),
                    children: [
                      _th('Cant.'),
                      _th('Descripcion'),
                      _th('P. Unit.', align: pw.TextAlign.right),
                      _th('Descuento', align: pw.TextAlign.right),
                      _th('Valor Total', align: pw.TextAlign.right),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _td('1'),
                      _td(itemDescription),
                      _td('\$${totalUSD.toStringAsFixed(2)}',
                          align: pw.TextAlign.right),
                      _td('\$${discountUSD.toStringAsFixed(2)}',
                          align: pw.TextAlign.right),
                      _td('\$${paidUSD.toStringAsFixed(2)}',
                          align: pw.TextAlign.right, bold: true),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // Totales alineados a la derecha sobre blanco
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 245,
                    child: pw.Table(
                      border: pw.TableBorder.all(color: _ruleLight, width: 0.6),
                      columnWidths: const {
                        0: pw.FlexColumnWidth(5.5),
                        1: pw.FlexColumnWidth(4.5),
                      },
                      children: [
                        _summaryRow(
                          'Subtotal USD',
                          '\$${totalUSD.toStringAsFixed(2)}',
                        ),
                        _summaryRow(
                          'Descuento',
                          '\$${discountUSD.toStringAsFixed(2)}',
                        ),
                        _summaryRow(
                          'Total Operacion (USD)',
                          '\$${paidUSD.toStringAsFixed(2)}',
                          bold: true,
                        ),
                        if (bcvRate > 0)
                          _summaryRow(
                            'Tasa BCV Referencial',
                            'Bs. ${bcvRate.toStringAsFixed(2)}',
                          ),
                        if (!isCurrencyContract && totalVES > 0)
                          _summaryRow(
                            'Total Equivalente Bs.',
                            'Bs. ${totalVES.toStringAsFixed(2)}',
                            bold: true,
                            accent: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),

              // Cronograma de cuotas si aplica
              if (installmentRows.isNotEmpty) ...[
                pw.Text(
                  'PLAN DE CUOTAS ($installments)',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _inkPrimary,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Table(
                  border: pw.TableBorder.all(color: _ruleLight, width: 0.6),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(2.8),
                    1: pw.FlexColumnWidth(1.5),
                    2: pw.FlexColumnWidth(1.5),
                    3: pw.FlexColumnWidth(1.8),
                    4: pw.FlexColumnWidth(1.6),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: _tableHeadBg),
                      children: [
                        _th('Concepto'),
                        _th('Fecha'),
                        _th('Monto USD', align: pw.TextAlign.right),
                        _th('Ref. / Bs.', align: pw.TextAlign.right),
                        _th('Detalle'),
                      ],
                    ),
                    ...installmentRows.map(
                      (row) => pw.TableRow(
                        children: [
                          _td(row[0]),
                          _td(row[1]),
                          _td(row[2], align: pw.TextAlign.right),
                          _td(row[3], align: pw.TextAlign.right),
                          _td(row[4]),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 18),
              ],

              // Firmas simples con línea superior
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(height: 0.8, color: _inkSecondary),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'COMPRAS NESO',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkPrimary,
                          ),
                        ),
                        pw.Text(
                          'Daniel Eduardo Martinez Brito',
                          style: const pw.TextStyle(
                            fontSize: 7.5,
                            color: _inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 32),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(height: 0.8, color: _inkSecondary),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Recibido Conforme',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkPrimary,
                          ),
                        ),
                        pw.Text(
                          'Firma y C.I. al momento de entrega',
                          style: const pw.TextStyle(
                            fontSize: 7.5,
                            color: _inkMuted,
                          ),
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
      final fileName = '$docNumberCode.pdf';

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

  static pw.Widget _metaLine(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _sanitizePdfText(label),
            style: const pw.TextStyle(fontSize: 7.5, color: _inkMuted),
          ),
          pw.Text(
            _sanitizePdfText(value),
            style: pw.TextStyle(
              fontSize: 7.6,
              fontWeight: pw.FontWeight.bold,
              color: _inkPrimary,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _labelCell(String text) {
    return pw.Container(
      color: _tableHeadBg,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
      child: pw.Text(
        _sanitizePdfText(text),
        style: pw.TextStyle(
          fontSize: 7.6,
          fontWeight: pw.FontWeight.bold,
          color: _inkSecondary,
        ),
      ),
    );
  }

  static pw.Widget _valueCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
      child: pw.Text(
        _sanitizePdfText(text),
        style: pw.TextStyle(
          fontSize: 7.8,
          fontWeight: pw.FontWeight.bold,
          color: _inkPrimary,
        ),
      ),
    );
  }

  static pw.Widget _th(String text, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        _sanitizePdfText(text),
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 7.6,
          fontWeight: pw.FontWeight.bold,
          color: _inkPrimary,
        ),
      ),
    );
  }

  static pw.Widget _td(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        _sanitizePdfText(text),
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 7.8,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: _inkSecondary,
        ),
      ),
    );
  }

  static pw.TableRow _summaryRow(
    String label,
    String value, {
    bool bold = false,
    bool accent = false,
  }) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: pw.Text(
            _sanitizePdfText(label),
            style: pw.TextStyle(
              fontSize: 7.8,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: accent ? _brandOrange : _inkSecondary,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: pw.Text(
            _sanitizePdfText(value),
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              fontSize: 7.8,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: accent ? _brandOrange : _inkPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
