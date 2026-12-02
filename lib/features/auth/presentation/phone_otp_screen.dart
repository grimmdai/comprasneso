import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'set_password_screen.dart';

class PhoneOtpScreen extends StatefulWidget {
  final String verificationId;
  final String phoneNumber;

  const PhoneOtpScreen({
    super.key,
    required this.verificationId,
    required this.phoneNumber,
  });

  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final TextEditingController _otpController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _openWhatsappAgain() async {
    final digits = widget.phoneNumber.replaceAll(RegExp(r'\D'), '');
    final normalized = digits.startsWith('58') ? digits : '58$digits';
    final message =
        'Su código de verificación de Compras Neso es: ${widget.verificationId}';
    final uri = Uri.parse(
        'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      final match = RegExp(r'\d{6}').firstMatch(data!.text!);
      if (match != null) {
        _otpController.text = match.group(0)!;
        await _verifyOtp();
      }
    }
  }

  Future<void> _verifyOtp() async {
    final otpCode = _otpController.text.trim();
    if (otpCode.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Ingresa el código completo de 6 dígitos.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    if (otpCode == widget.verificationId) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('¡Verificación exitosa! Crea tu contraseña.'),
            backgroundColor: Colors.green),
      );

      final isEmail = widget.phoneNumber.contains('@');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SetPasswordScreen(
            verifiedEmail: isEmail ? widget.phoneNumber.trim() : null,
            verifiedPhone: !isEmail ? widget.phoneNumber.trim() : null,
          ),
        ),
      );
    } else {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Código de verificación inválido.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEmail = widget.phoneNumber.contains('@');

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: NesoColors.primary),
        title: const Text('Verificación de Seguridad',
            style: TextStyle(color: Colors.white, fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ingresa el código generado',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                isEmail
                    ? 'Hemos enviado un código de verificación a tu correo ${widget.phoneNumber}.'
                    : 'Abre WhatsApp en el número ${widget.phoneNumber}, copia el código de 6 dígitos y pégalo aquí.',
                style:
                    const TextStyle(color: NesoColors.textMuted, fontSize: 14),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    letterSpacing: 8,
                    fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '000000',
                  hintStyle: TextStyle(
                      color: Colors.grey.withValues(alpha: 0.5),
                      letterSpacing: 8),
                  filled: true,
                  fillColor: NesoColors.surface,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: NesoColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _pasteFromClipboard,
                    icon: const Icon(Icons.content_paste_rounded,
                        size: 16, color: NesoColors.primary),
                    label: const Text('Pegar código',
                        style: TextStyle(
                            color: NesoColors.primary,
                            fontWeight: FontWeight.bold)),
                  ),
                  if (!isEmail)
                    TextButton.icon(
                      onPressed: _openWhatsappAgain,
                      icon: const Icon(Icons.open_in_new_rounded,
                          size: 16, color: NesoColors.primary),
                      label: const Text('Abrir WhatsApp',
                          style: TextStyle(
                              color: NesoColors.primary,
                              fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NesoColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _isLoading ? null : _verifyOtp,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.black, strokeWidth: 2.5),
                        )
                      : const Text(
                          'Verificar e Ingresar',
                          style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
