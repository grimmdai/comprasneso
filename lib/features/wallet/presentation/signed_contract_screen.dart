import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import 'package:comprasneso/features/catalog/data/contract_document_service.dart';
import 'package:comprasneso/features/wallet/presentation/neso_invoice_screen.dart';

class SignedContractScreen extends StatefulWidget {
  final Map<String, dynamic> contractData;
  final String orderId;
  final List installmentsList;

  const SignedContractScreen({
    super.key,
    required this.contractData,
    required this.orderId,
    this.installmentsList = const [],
  });

  @override
  State<SignedContractScreen> createState() => _SignedContractScreenState();
}

class _SignedContractScreenState extends State<SignedContractScreen> {
  String _contractText = '';
  bool _isLoading = true;
  List<List<Offset>> _signatureStrokes = const [];

  double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? fallback;
  }

  int _toInt(dynamic value, [int fallback = 0]) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  List<List<Offset>> _parseSignatureStrokes(dynamic rawSignature) {
    if (rawSignature is! Map) return const [];
    final rawStrokes = rawSignature['strokes'];
    if (rawStrokes is! List) return const [];

    final parsed = <List<Offset>>[];
    for (final strokeItem in rawStrokes) {
      if (strokeItem is! Map) continue;
      final rawPoints = strokeItem['points'];
      if (rawPoints is! List) continue;
      final pts = <Offset>[];
      for (final pt in rawPoints) {
        if (pt is Map) {
          final x = _toDouble(pt['x'], double.nan);
          final y = _toDouble(pt['y'], double.nan);
          if (!x.isNaN && !y.isNaN) {
            pts.add(Offset(x, y));
          }
        }
      }
      if (pts.isNotEmpty) {
        parsed.add(pts);
      }
    }
    return parsed;
  }

  @override
  void initState() {
    super.initState();
    _signatureStrokes = _parseSignatureStrokes(widget.contractData['signature']);
    _buildContract();
  }

  Future<void> _buildContract() async {
    final uid = (widget.contractData['userId'] ?? '').toString();
    Map<String, dynamic>? userMap;
    if (uid.isNotEmpty) {
      final snap =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (snap.exists && snap.data() != null) {
        userMap = Map<String, dynamic>.from(snap.data()!);
      }
    }

    final nameParts = [
      userMap?['firstName'],
      userMap?['secondName'],
      userMap?['firstLastName'],
      userMap?['secondLastName'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).join(' ');

    final docType = (userMap?['docType'] ?? 'V').toString().trim();
    final docNumber = (userMap?['docNumber'] ?? '').toString().trim();
    final cedula = docNumber.isNotEmpty ? '$docType-$docNumber' : '____________';

    final rawAddr = userMap?['address'];
    String address = '';
    if (rawAddr is Map) {
      address = [
        rawAddr['street'],
        rawAddr['municipality'],
        rawAddr['city'],
        rawAddr['state'],
      ]
          .where((e) => e != null && e.toString().trim().isNotEmpty)
          .join(', ');
    }

    final shippingSummary =
        (widget.contractData['shippingAddressSummary'] ?? '').toString().trim();
    if (address.isEmpty && shippingSummary.isNotEmpty) {
      address = shippingSummary;
    }

    final phone = (userMap?['whatsapp'] ??
            userMap?['phoneNumber'] ??
            '____________')
        .toString();
    final email = (userMap?['email'] ??
            widget.contractData['clientEmail'] ??
            '________________________')
        .toString();

    final clientFields = {
      'name': nameParts.isNotEmpty
          ? nameParts
          : (widget.contractData['clientName'] ?? '________________________')
              .toString(),
      'cedula': cedula,
      'address': address.isNotEmpty ? address : '________________________',
      'phone': phone.isNotEmpty ? phone : '____________',
      'email': email.isNotEmpty ? email : '________________________',
    };

    final rawName =
        (widget.contractData['productName'] ?? 'Producto NESO').toString();
    final rawVariant =
        (widget.contractData['variantLabel'] ?? 'Estándar').toString();
    final cleanBase = ProductTitleFormatter.cleanBaseName(rawName);
    final cleanVariant = ProductTitleFormatter.cleanVariantLabel(rawVariant);

    final product = Product(
      id: (widget.contractData['productId'] ?? '').toString(),
      name: cleanBase,
      brand: (widget.contractData['brand'] ?? 'NESO').toString(),
      category: 'Tecnología',
      imageUrl: '',
      priceUSD: _toDouble(
        widget.contractData['totalPriceUSD'] ??
            widget.contractData['amountUSD'],
      ),
      description: '',
      variant: cleanVariant,
    );

    final text = ContractDocumentService.buildContractText(
      product: product,
      variantLabel: cleanVariant,
      installments: _toInt(widget.contractData['installments']),
      installmentAmount:
          _toDouble(widget.contractData['installmentAmountUSD']),
      bcvRate: _toDouble(widget.contractData['bcvRate'], 918.77),
      paymentFrequency:
          (widget.contractData['paymentFrequency'] ?? 'Quincenal').toString(),
      clientFields: clientFields,
    );

    if (!mounted) return;
    setState(() {
      _contractText = text;
      _isLoading = false;
    });
  }

  String _sanitizePdfText(String input) {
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

  pw.Widget _buildPdfSignatureBox(String shortId) {
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = -double.infinity;
    double maxY = -double.infinity;

    for (final stroke in _signatureStrokes) {
      for (final pt in stroke) {
        if (pt.dx < minX) minX = pt.dx;
        if (pt.dy < minY) minY = pt.dy;
        if (pt.dx > maxX) maxX = pt.dx;
        if (pt.dy > maxY) maxY = pt.dy;
      }
    }

    final hasValidBounds = _signatureStrokes.isNotEmpty &&
        minX.isFinite &&
        minY.isFinite &&
        maxX.isFinite &&
        maxY.isFinite;

    const double boxW = 240;
    const double boxH = 72;
    const double pad = 8;

    final spanW = hasValidBounds ? (maxX - minX) : 0.0;
    final spanH = hasValidBounds ? (maxY - minY) : 0.0;
    final scaleX = spanW > 1 ? (boxW - pad * 2) / spanW : 1.0;
    final scaleY = spanH > 1 ? (boxH - pad * 2) / spanH : 1.0;
    final scale = (scaleX < scaleY ? scaleX : scaleY).clamp(0.15, 1.5);

    final offsetX = pad + ((boxW - pad * 2) - spanW * scale) / 2;
    final offsetY = pad + ((boxH - pad * 2) - spanH * scale) / 2;

    return pw.Container(
      width: boxW,
      height: boxH,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey600, width: 0.8),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: hasValidBounds
          ? pw.CustomPaint(
              size: const PdfPoint(boxW, boxH),
              painter: (PdfGraphics canvas, PdfPoint size) {
                canvas
                  ..setStrokeColor(PdfColors.black)
                  ..setLineWidth(1.6);

                for (final stroke in _signatureStrokes) {
                  if (stroke.isEmpty) continue;
                  final firstX = offsetX + (stroke.first.dx - minX) * scale;
                  final firstY =
                      boxH - (offsetY + (stroke.first.dy - minY) * scale);

                  if (stroke.length == 1) {
                    canvas
                      ..drawEllipse(firstX, firstY, 1.2, 1.2)
                      ..strokePath();
                    continue;
                  }

                  canvas.moveTo(firstX, firstY);
                  for (int i = 1; i < stroke.length; i++) {
                    final px = offsetX + (stroke[i].dx - minX) * scale;
                    final py =
                        boxH - (offsetY + (stroke[i].dy - minY) * scale);
                    canvas.lineTo(px, py);
                  }
                  canvas.strokePath();
                }
              },
            )
          : pw.Center(
              child: pw.Text(
                'Firmado digitalmente - Ref. $shortId',
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ),
    );
  }

  Future<void> _downloadSignedContractPdf() async {
    try {
      final pdf = pw.Document();
      final shortId = widget.orderId.length > 6
          ? widget.orderId.substring(0, 6).toUpperCase()
          : widget.orderId.toUpperCase();
      final fileName = 'Contrato-NESO-$shortId.pdf';
      final paragraphs = _sanitizePdfText(_contractText).split('\n');

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(24),
          build: (pw.Context ctx) {
            return [
              ...paragraphs.map(
                (line) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 2.5),
                  child: pw.Text(
                    line.isEmpty ? ' ' : line,
                    style: const pw.TextStyle(fontSize: 9.2),
                  ),
                ),
              ),
              pw.SizedBox(height: 14),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'FIRMA DEL CLIENTE:',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      _buildPdfSignatureBox(shortId),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        width: 170,
                        height: 1,
                        color: PdfColors.black,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'NESO - Daniel E. Martinez B.',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'RIF: V-30707210-2',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ],
                  ),
                ],
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo generar el PDF del contrato: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawName =
        (widget.contractData['productName'] ?? 'Contrato NESO').toString();
    final rawVariant =
        (widget.contractData['variantLabel'] ?? '').toString();
    final title = ProductTitleFormatter.formatModelAndVariant(
      rawName,
      rawVariant,
      separator: '•',
    );

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: NesoColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: NesoColors.primary),
        title: const Text(
          'Contrato Firmado',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Descargar Contrato PDF',
            icon: const Icon(
              Icons.picture_as_pdf_rounded,
              color: NesoColors.primary,
            ),
            onPressed: _isLoading ? null : _downloadSignedContractPdf,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: NesoColors.primary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: NesoColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: NesoColors.primary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: NesoColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF2A2A2A)),
                    ),
                    child: SelectableText(
                      _contractText,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Firma del cliente registrada:',
                    style: TextStyle(
                      color: NesoColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 150,
                    decoration: BoxDecoration(
                      color: NesoColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _signatureStrokes.isNotEmpty
                            ? NesoColors.primary.withValues(alpha: 0.6)
                            : const Color(0xFF2A2A2A),
                      ),
                    ),
                    child: _signatureStrokes.isEmpty
                        ? const Center(
                            child: Text(
                              'No se encontraron trazos de firma en este contrato.',
                              style: TextStyle(
                                color: NesoColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: CustomPaint(
                              painter: _SignatureViewerPainter(
                                strokes: _signatureStrokes,
                              ),
                              size: Size.infinite,
                            ),
                          ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NesoColors.primary,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text(
                        'Descargar Contrato Firmado (PDF)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: _downloadSignedContractPdf,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: NesoColors.primary,
                        side: const BorderSide(color: NesoColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.receipt_long_rounded),
                      label: const Text(
                        'Ver / Descargar Factura',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NesoInvoiceScreen(
                              contractData: Map<String, dynamic>.from(
                                widget.contractData,
                              ),
                              orderId: widget.orderId,
                              installmentsList: widget.installmentsList,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SignatureViewerPainter extends CustomPainter {
  final List<List<Offset>> strokes;

  const _SignatureViewerPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = NesoColors.primary
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 1.5, paint);
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignatureViewerPainter oldDelegate) {
    return oldDelegate.strokes != strokes;
  }
}