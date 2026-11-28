import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';

class WhatsappVerificationWidget extends StatefulWidget {
  final TextEditingController whatsappController;
  final Function(bool isVerified) onVerificationChanged;

  const WhatsappVerificationWidget({
    super.key,
    required this.whatsappController,
    required this.onVerificationChanged,
  });

  @override
  State<WhatsappVerificationWidget> createState() => _WhatsappVerificationWidgetState();
}

class _WhatsappVerificationWidgetState extends State<WhatsappVerificationWidget> {
  bool _isCodeSent = false;
  bool _isPhoneVerified = false;
  bool _isLoading = false;
  String? _generatedCode;
  String? _statusMessage;
  bool _isSuccessMessage = false;

  final List<TextEditingController> _otpControllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String _normalizeVeDigits(String rawPhone) {
    String cleanDigits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (cleanDigits.startsWith('0') && cleanDigits.length > 10) {
      cleanDigits = cleanDigits.substring(1);
    }
    if (!cleanDigits.startsWith('58')) {
      cleanDigits = '58$cleanDigits';
    }
    return cleanDigits;
  }

  Future<void> _sendCode() async {
    final phone = widget.whatsappController.text.trim();
    final digitsOnly = phone.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un número de WhatsApp válido de 10 dígitos.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    final random = Random.secure();
    final code = (100000 + random.nextInt(900000)).toString();
    final normalizedPhone = _normalizeVeDigits(digitsOnly);
    final message = 'Su código de verificación de Compras Neso es: $code';
    final whatsappUri = Uri.parse(
      'https://wa.me/$normalizedPhone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception('No se pudo abrir WhatsApp.');
      }

      if (!mounted) return;
      setState(() {
        _generatedCode = code;
        _isCodeSent = true;
        _isPhoneVerified = false;
        _isLoading = false;
        _statusMessage = 'Código generado. Cópialo desde WhatsApp y pégalo aquí.';
        _isSuccessMessage = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isSuccessMessage = false;
        _statusMessage = 'No se pudo abrir WhatsApp. Verifica que esté instalado.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al abrir WhatsApp: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _confirmCode() {
    final inputCode = _otpControllers.map((c) => c.text).join();

    if (inputCode.length < 6) {
      setState(() {
        _isSuccessMessage = false;
        _statusMessage = 'Por favor completa los 6 dígitos.';
      });
      return;
    }

    if (_generatedCode == null) {
      setState(() {
        _isSuccessMessage = false;
        _statusMessage = 'Primero debes generar el código.';
      });
      return;
    }

    if (inputCode == _generatedCode) {
      setState(() {
        _isPhoneVerified = true;
        _isSuccessMessage = true;
        _statusMessage = 'Número verificado con éxito';
      });
      widget.onVerificationChanged(true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Número de WhatsApp verificado correctamente!'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      setState(() {
        _isPhoneVerified = false;
        _isSuccessMessage = false;
        _statusMessage = 'Código incorrecto. Verifica el código e intenta de nuevo.';
      });
      widget.onVerificationChanged(false);
    }
  }

  Future<void> _pasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data != null && data.text != null) {
      final match = RegExp(r'\d{6}').firstMatch(data.text!);
      final code = match?.group(0) ?? data.text!.replaceAll(RegExp(r'\D'), '');
      if (code.length >= 6) {
        for (int i = 0; i < 6; i++) {
          _otpControllers[i].text = code[i];
        }
        FocusScope.of(context).unfocus();
        _confirmCode();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Número de WhatsApp / Teléfono',
          style: TextStyle(color: NesoColors.primary, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: NesoColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _isPhoneVerified ? Colors.green : const Color(0xFF333333),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: Color(0xFF333333), width: 1.2)),
                ),
                child: const Text('🇻🇪 +58', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: TextFormField(
                  controller: widget.whatsappController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  enabled: !_isPhoneVerified && !_isLoading,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: const InputDecoration(
                    hintText: '4121234567',
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    counterText: '',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: _isPhoneVerified
                    ? const Icon(Icons.check_circle_rounded, color: Colors.green, size: 26)
                    : TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: NesoColors.primary.withValues(alpha: 0.15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _isLoading ? null : _sendCode,
                        child: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(color: NesoColors.primary, strokeWidth: 2),
                              )
                            : const Text(
                                'Obtener código',
                                style: TextStyle(color: NesoColors.primary, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                      ),
              ),
            ],
          ),
        ),
        if (_isCodeSent && !_isPhoneVerified) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (index) {
              return SizedBox(
                width: 44,
                height: 52,
                child: TextFormField(
                  controller: _otpControllers[index],
                  focusNode: _otpFocusNodes[index],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 1,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: NesoColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF333333)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: NesoColors.primary, width: 1.5),
                    ),
                  ),
                  onChanged: (value) {
                    if (value.isNotEmpty && index < 5) {
                      _otpFocusNodes[index + 1].requestFocus();
                    } else if (value.isEmpty && index > 0) {
                      _otpFocusNodes[index - 1].requestFocus();
                    }
                  },
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: _pasteClipboard,
                icon: const Icon(Icons.content_paste_rounded, size: 16, color: NesoColors.primary),
                label: const Text(
                  'Pegar código',
                  style: TextStyle(color: NesoColors.primary, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _isLoading ? null : _confirmCode,
                child: const Text(
                  'Confirmar código',
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
        if (_statusMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _statusMessage!,
            style: TextStyle(
              color: _isSuccessMessage ? Colors.green : NesoColors.textMuted,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}
