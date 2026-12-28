import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';

class NesoInvoicePdfService {
  static const PdfColor _brandOrange = PdfColor.fromInt(0xFFF88802);
  static const PdfColor _inkDark = PdfColor.fromInt(0xFF18181B);
  static const PdfColor _inkBody = PdfColor.fromInt(0xFF27272A);
  static const PdfColor _inkMuted = PdfColor.fromInt(0xFF6B7280);
  static const PdfColor _lineGrey = PdfColor.fromInt(0xFFD1D5DB);
  static const PdfColor _rowTint = PdfColor.fromInt(0xFFF9FAFB);
  static const PdfColor _orangeSoft = PdfColor.fromInt(0xFFFFF7ED);
  static const PdfColor _paidBg = PdfColor.fromInt(0xFFECFDF5);
  static const PdfColor _paidInk = PdfColor.fromInt(0xFF065F46);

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
        final statusText = _sanitizePdfText(
          isPaid ? 'PAGADO (Ref: $reference)' : 'PENDIENTE',
        );

        installmentRows.add([
          cuotLabel,
          cuotDate,
          '\$${amt.toStringAsFixed(2)}',
          isCurrencyContract || bcvRate <= 0
              ? 'USD'
              : 'Bs. ${amtVes.toStringAsFixed(2)}',
          statusText,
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
          _sanitizePdfText('$paymentMethod / Ref: $reference'),
        ]);
      }

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.fromLTRB(26, 24, 26, 26),
          footer: (pw.Context ctx) => pw.Container(
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: _lineGrey, width: 0.8)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'COMPRAS NESO - Comprobante Comercial No Fiscal | RIF: V-30707210-2',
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
              // Franja superior de marca
              pw.Container(height: 5, color: _brandOrange),
              pw.SizedBox(height: 10),

              // Cabecera tipo Datalink (Izquierda: Empresa / Derecha: Documento)
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 6,
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (logoImage != null)
                          pw.Container(
                            width: 54,
                            height: 54,
                            padding: const pw.EdgeInsets.all(5),
                            margin: const pw.EdgeInsets.only(right: 10),
                            decoration: pw.BoxDecoration(
                              border: pw.Border.all(color: _lineGrey, width: 0.9),
                              borderRadius: pw.BorderRadius.circular(6),
                            ),
                            child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                          ),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'COMPRAS NESO',
                                style: pw.TextStyle(
                                  fontSize: 15,
                                  fontWeight: pw.FontWeight.bold,
                                  color: _inkDark,
                                ),
                              ),
                              pw.Text(
                                'RIF: V-30707210-2  |  Titular: Daniel Eduardo Martinez Brito',
                                style: const pw.TextStyle(
                                  fontSize: 7.8,
                                  color: _inkBody,
                                ),
                              ),
                              pw.Text(
                                'La Asuncion, Municipio Arismendi, Nueva Esparta, Venezuela',
                                style: const pw.TextStyle(
                                  fontSize: 7.5,
                                  color: _inkMuted,
                                ),
                              ),
                              pw.Text(
                                'Tel: (0424) 8035200  |  Correo: clientesneso@gmail.com',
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
                  ),
                  pw.SizedBox(width: 12),
                  pw.Container(
                    width: 185,
                    padding: const pw.EdgeInsets.all(9),
                    decoration: pw.BoxDecoration(
                      color: _rowTint,
                      border: pw.Border.all(color: _lineGrey, width: 0.9),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          width: double.infinity,
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          color: _inkDark,
                          child: pw.Text(
                            'FACTURA / COMPROBANTE',
                            style: pw.TextStyle(
                              color: _brandOrange,
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        _metaRow('N° Documento:', docNumberCode),
                        _metaRow('N° Control:', controlNumber),
                        _metaRow('Fecha Emision:', issueDate),
                        _metaRow(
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
              pw.SizedBox(height: 12),

              // Datos del cliente en grilla limpia
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: _lineGrey, width: 0.9),
                ),
                child: pw.Column(
                  children: [
                    _bandHeader('DATOS DEL CLIENTE Y ENTREGA'),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Column(
                        children: [
                          pw.Row(
                            children: [
                              pw.Expanded(
                                flex: 6,
                                child: _kvInline('Razon Social:', clientName),
                              ),
                              pw.Expanded(
                                flex: 4,
                                child: _kvInline('C.I. / RIF:', docText),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 4),
                          pw.Row(
                            children: [
                              pw.Expanded(
                                flex: 6,
                                child: _kvInline('Telefono / WhatsApp:', phoneText),
                              ),
                              pw.Expanded(
                                flex: 4,
                                child: _kvInline(
                                  'Ciudad / Estado:',
                                  locationText.isNotEmpty
                                      ? locationText
                                      : 'No especificado',
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 4),
                          _kvInline(
                            'Direccion de Entrega:',
                            addressText.isNotEmpty
                                ? addressText
                                : 'No especificada',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // Detalle de productos / servicios (anchos explícitos)
              _bandHeader('DETALLE DE PRODUCTOS / SERVICIOS'),
              pw.Table(
                border: pw.TableBorder.all(color: _lineGrey, width: 0.8),
                columnWidths: const {
                  0: pw.FlexColumnWidth(0.9),
                  1: pw.FlexColumnWidth(3.6),
                  2: pw.FlexColumnWidth(2.4),
                  3: pw.FlexColumnWidth(1.3),
                  4: pw.FlexColumnWidth(1.2),
                  5: pw.FlexColumnWidth(1.4),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: _rowTint),
                    children: [
                      _th('Cant.'),
                      _th('Descripcion'),
                      _th('Metodo / Ref.'),
                      _th('P. Unit.', align: pw.TextAlign.right),
                      _th('Desc.', align: pw.TextAlign.right),
                      _th('Total USD', align: pw.TextAlign.right),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _td('1'),
                      _td(itemDescription),
                      _td('$paymentMethod\nRef: $reference'),
                      _td('\$${totalUSD.toStringAsFixed(2)}',
                          align: pw.TextAlign.right),
                      _td('-\$${discountUSD.toStringAsFixed(2)}',
                          align: pw.TextAlign.right),
                      _td('\$${paidUSD.toStringAsFixed(2)}',
                          align: pw.TextAlign.right, bold: true),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // Cierre de pago y totales (estilo Datalink)
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: _lineGrey, width: 0.8),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _bandHeader('FORMA DE PAGO Y VERIFICACION'),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                _kvInline('Metodo:', paymentMethod),
                                pw.SizedBox(height: 3),
                                _kvInline('Referencia:', reference),
                                pw.SizedBox(height: 3),
                                _kvInline(
                                  'Tasa BCV Ref.:',
                                  bcvRate > 0
                                      ? 'Bs. ${bcvRate.toStringAsFixed(2)}'
                                      : 'Operacion en divisas',
                                ),
                                pw.SizedBox(height: 7),
                                pw.Container(
                                  width: double.infinity,
                                  padding: const pw.EdgeInsets.all(6),
                                  color: _paidBg,
                                  child: pw.Text(
                                    'Estado: Operacion registrada en Compras NESO.',
                                    style: pw.TextStyle(
                                      color: _paidInk,
                                      fontSize: 7.6,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: _lineGrey, width: 0.8),
                      ),
                      child: pw.Column(
                        children: [
                          _bandHeader('RESUMEN DE TOTALES'),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Column(
                              children: [
                                _totalRow(
                                  'Subtotal USD:',
                                  '\$${totalUSD.toStringAsFixed(2)}',
                                ),
                                _totalRow(
                                  'Descuento Unico:',
                                  '-\$${discountUSD.toStringAsFixed(2)}',
                                ),
                                pw.Divider(color: _lineGrey, height: 8),
                                _totalRow(
                                  'Total Operacion (USD):',
                                  '\$${paidUSD.toStringAsFixed(2)}',
                                  bold: true,
                                ),
                                if (!isCurrencyContract && totalVES > 0)
                                  _totalRow(
                                    'Equivalente Bs (BCV):',
                                    'Bs. ${totalVES.toStringAsFixed(2)}',
                                    bold: true,
                                    accent: true,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),

              // Cronograma de cuotas
              if (installmentRows.isNotEmpty) ...[
                _bandHeader(
                  installments > 0
                      ? 'CRONOGRAMA Y ABONOS (PLAN $installments CUOTAS)'
                      : 'REGISTRO DE ABONO',
                ),
                pw.Table(
                  border: pw.TableBorder.all(color: _lineGrey, width: 0.8),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(2.4),
                    1: pw.FlexColumnWidth(1.3),
                    2: pw.FlexColumnWidth(1.2),
                    3: pw.FlexColumnWidth(1.5),
                    4: pw.FlexColumnWidth(2.6),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: _rowTint),
                      children: [
                        _th('Cuota'),
                        _th('Vencimiento'),
                        _th('Monto USD', align: pw.TextAlign.right),
                        _th('Ref. / Bs', align: pw.TextAlign.right),
                        _th('Estado'),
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
                pw.SizedBox(height: 16),
              ],

              // Firmas
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(height: 0.9, color: _inkDark),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'COMPRAS NESO - Firma Autorizada',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkDark,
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
                  pw.SizedBox(width: 28),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(height: 0.9, color: _inkDark),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Recibido Conforme (Cliente)',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: _inkDark,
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

  static pw.Widget _bandHeader(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: const pw.BoxDecoration(
        color: _orangeSoft,
        border: pw.Border(
          left: pw.BorderSide(color: _brandOrange, width: 3),
          bottom: pw.BorderSide(color: _lineGrey, width: 0.6),
        ),
      ),
      child: pw.Text(
        _sanitizePdfText(title),
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: _inkDark,
        ),
      ),
    );
  }

  static pw.Widget _metaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.3),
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
              color: _inkDark,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _kvInline(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          _sanitizePdfText('$label '),
          style: pw.TextStyle(
            fontSize: 7.8,
            fontWeight: pw.FontWeight.bold,
            color: _inkMuted,
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            _sanitizePdfText(value),
            style: pw.TextStyle(
              fontSize: 7.8,
              fontWeight: pw.FontWeight.bold,
              color: _inkBody,
            ),
          ),
        ),
      ],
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
          color: _inkDark,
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
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5.5),
      child: pw.Text(
        _sanitizePdfText(text),
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 7.7,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: _inkBody,
        ),
      ),
    );
  }

  static pw.Widget _totalRow(
    String label,
    String value, {
    bool bold = false,
    bool accent = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _sanitizePdfText(label),
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: accent ? _brandOrange : _inkBody,
            ),
          ),
          pw.Text(
            _sanitizePdfText(value),
            style: pw.TextStyle(
              fontSize: 8.2,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: accent ? _brandOrange : _inkDark,
            ),
          ),
        ],
      ),
    );
  }
}
