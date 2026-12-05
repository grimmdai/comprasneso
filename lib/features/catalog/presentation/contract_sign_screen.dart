import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/features/catalog/data/contract_document_service.dart';
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';
import 'contract_checkout_screen.dart';
import 'widgets/contract_product_summary_card.dart';
import 'widgets/contract_signature_pad.dart';
import 'widgets/contract_text_box.dart';

class ContractSignScreen extends StatefulWidget {
  final Product product;
  final String variantLabel;
  final int installments;
  final double installmentAmount;
  final double bcvRate;
  final String paymentFrequency;

  const ContractSignScreen({
    super.key,
    required this.product,
    required this.variantLabel,
    required this.installments,
    required this.installmentAmount,
    this.bcvRate = 918.77,
    this.paymentFrequency = 'Quincenal',
  });

  @override
  State<ContractSignScreen> createState() => _ContractSignScreenState();
}

class _ContractSignScreenState extends State<ContractSignScreen> {
  bool _hasReadContract = false;
  bool _agreesWithContract = false;
  bool _isLoadingClient = true;
  bool _isSigning = false;

  late double _activeBcvRate;
  Map _clientFields = const {};
  String _contractText = '';
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];

  @override
  void initState() {
    super.initState();
    _activeBcvRate = widget.bcvRate > 0 ? widget.bcvRate : 36.5;
    _loadContractData();
  }

  String _composeContractText(Map clientFields, double bcvRate) {
    return ContractDocumentService.buildContractText(
      product: widget.product,
      variantLabel: widget.variantLabel,
      installments: widget.installments,
      installmentAmount: widget.installmentAmount,
      bcvRate: bcvRate,
      paymentFrequency: widget.paymentFrequency,
      clientFields: clientFields,
    );
  }

  Future<void> _loadContractData() async {
    final results = await Future.wait([
      ContractDocumentService.loadClientFields(),
      BcvRateService.fetchBcvRate(),
    ]);
    if (!mounted) return;

    final loadedFields = results[0] as Map;
    final fetchedRate = results[1] as double;
    final rateToUse = fetchedRate > 0 ? fetchedRate : _activeBcvRate;

    setState(() {
      _clientFields = loadedFields;
      _activeBcvRate = rateToUse;
      _contractText = _composeContractText(loadedFields, rateToUse);
      _isLoadingClient = false;
    });
  }

  bool get _hasSignature => _strokes.any((stroke) => stroke.isNotEmpty);
  bool get _canConfirm =>
      _hasReadContract && _agreesWithContract && _hasSignature;

  double get _amountDueTodayUSD {
    if (widget.installments <= 0) return widget.product.priceUSD;
    return widget.installmentAmount > 0
        ? widget.installmentAmount
        : widget.product.priceUSD / widget.installments;
  }

  void _setSigning(bool signing) {
    if (_isSigning != signing) {
      setState(() => _isSigning = signing);
    }
  }

  void _startStroke(Offset pos) {
    setState(() {
      _isSigning = true;
      _currentStroke = [pos];
      _strokes.add(_currentStroke);
    });
  }

  void _updateStroke(Offset pos) {
    if (_currentStroke.isEmpty) {
      _startStroke(pos);
      return;
    }
    setState(() {
      _currentStroke.add(pos);
    });
  }

  void _endStroke() {
    _currentStroke = [];
    _setSigning(false);
  }

  void _clearSignature() {
    setState(() {
      _strokes.clear();
      _currentStroke = [];
      _isSigning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final amountUSD = _amountDueTodayUSD;
    final amountVES = amountUSD * _activeBcvRate;

    final planSummary = widget.installments == 0
        ? 'Contado — REF. ${widget.product.priceUSD.toStringAsFixed(2)}'
        : '${widget.installments} cuotas (${widget.paymentFrequency}) · Hoy: REF. ${amountUSD.toStringAsFixed(2)}';

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        title: const Text(
          'Contrato de Financiamiento',
          style: TextStyle(
            color: NesoColors.textLight,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: NesoColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: NesoColors.primary),
      ),
      body: SingleChildScrollView(
        physics: _isSigning
            ? const NeverScrollableScrollPhysics()
            : const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ContractProductSummaryCard(
              product: widget.product,
              variantLabel: widget.variantLabel,
              planSummary: planSummary,
            ),
            const SizedBox(height: 14),
            ContractTextBox(
              contractText: _contractText,
              isLoading: _isLoadingClient,
            ),
            const SizedBox(height: 12),
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _hasReadContract
                      ? NesoColors.primary.withValues(alpha: 0.5)
                      : Colors.white12,
                ),
              ),
              child: CheckboxListTile(
                value: _hasReadContract,
                onChanged: (val) =>
                    setState(() => _hasReadContract = val ?? false),
                activeColor: NesoColors.primary,
                checkColor: Colors.black,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Confirmo que he leído íntegramente el contrato.',
                  style: TextStyle(color: NesoColors.textLight, fontSize: 13),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _agreesWithContract
                      ? NesoColors.primary.withValues(alpha: 0.5)
                      : Colors.white12,
                ),
              ),
              child: CheckboxListTile(
                value: _agreesWithContract,
                onChanged: (val) =>
                    setState(() => _agreesWithContract = val ?? false),
                activeColor: NesoColors.primary,
                checkColor: Colors.black,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Afirmo que estoy de acuerdo con todas las cláusulas y condiciones establecidas.',
                  style: TextStyle(color: NesoColors.textLight, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ContractSignaturePad(
              strokes: _strokes,
              hasSignature: _hasSignature,
              onStrokeStart: _startStroke,
              onStrokeUpdate: _updateStroke,
              onStrokeEnd: _endStroke,
              onClear: _clearSignature,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  disabledBackgroundColor: Colors.white12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _canConfirm
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ContractCheckoutScreen(
                              product: widget.product,
                              variantLabel: widget.variantLabel,
                              installments: widget.installments,
                              installmentAmount: widget.installmentAmount,
                              paymentFrequency: widget.paymentFrequency,
                              amountUSD: amountUSD,
                              amountVES: amountVES,
                              bcvRate: _activeBcvRate,
                              signatureStrokes: _strokes,
                            ),
                          ),
                        );
                      }
                    : null,
                child: Text(
                  'CONFIRMAR CONTRATO Y FIRMA',
                  style: TextStyle(
                    color: _canConfirm ? Colors.black : NesoColors.textMuted,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
