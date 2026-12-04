import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/services/biometric_service.dart';
import 'package:comprasneso/core/tour/neso_tour_storage.dart';
import 'package:comprasneso/features/auth/presentation/widgets/whatsapp_verification_widget.dart';
import 'package:comprasneso/features/auth/presentation/widgets/personal_info_section.dart';
import 'package:comprasneso/features/auth/presentation/widgets/identity_section.dart';
import 'package:comprasneso/features/auth/presentation/widgets/fiscal_address_section.dart';
import 'package:comprasneso/features/home/presentation/main_screen.dart';
import 'package:comprasneso/features/auth/data/user_repository.dart';
import '../../../core/constants/app_colors.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';

class RegistrationScreen extends StatefulWidget {
  final String? initialEmail;
  final String? initialWhatsapp;
  final String? password;

  const RegistrationScreen({
    super.key,
    this.initialEmail,
    this.initialWhatsapp,
    this.password,
  });

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final UserRepository _userRepository = UserRepository();
  final BiometricService _biometricService = BiometricService();
  bool _isLoading = false;

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _secondNameController = TextEditingController();
  final TextEditingController _firstLastNameController =
      TextEditingController();
  final TextEditingController _secondLastNameController =
      TextEditingController();

  DateTime? _selectedBirthDate;
  int? _calculatedAge;
  final TextEditingController _birthDateController = TextEditingController();

  String _docType = 'V';
  final TextEditingController _docNumberController = TextEditingController();

  final TextEditingController _whatsappController = TextEditingController();
  bool _isPhoneVerified = false;

  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _municipalityController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _zipController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialWhatsapp != null &&
        widget.initialWhatsapp!.trim().isNotEmpty) {
      String clean =
          widget.initialWhatsapp!.trim().replaceAll(RegExp(r'\D'), '');
      if (clean.startsWith('58') && clean.length > 10) {
        clean = clean.substring(2);
      }
      _whatsappController.text = clean;
      if (clean.length >= 10) {
        _isPhoneVerified = true;
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _secondNameController.dispose();
    _firstLastNameController.dispose();
    _secondLastNameController.dispose();
    _birthDateController.dispose();
    _docNumberController.dispose();
    _whatsappController.dispose();
    _stateController.dispose();
    _municipalityController.dispose();
    _cityController.dispose();
    _streetController.dispose();
    _zipController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthDate(BuildContext context) async {
    final DateTime initialDate = DateTime(2005, 1, 1);
    final DateTime firstDate = DateTime(1930);
    final DateTime lastDate = DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: NesoColors.primary,
              onPrimary: Colors.black,
              surface: NesoColors.surface,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final now = DateTime.now();
      int age = now.year - picked.year;
      if (now.month < picked.month ||
          (now.month == picked.month && now.day < picked.day)) {
        age--;
      }

      setState(() {
        _selectedBirthDate = picked;
        _calculatedAge = age;
        _birthDateController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
    }
  }

  Future<void> _offerBiometricSetup(String cleanPassword) async {
    if (!mounted || cleanPassword.isEmpty) return;

    final supported = await _biometricService.isDeviceSupported();
    if (!supported || !mounted) return;

    final wantsBiometrics = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: NesoColors.surface,
        title: const Text(
          'Activar Acceso Biométrico',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          '¿Deseas vincular tu huella o biometría ahora para iniciar sesión más rápido en futuras entradas?',
          style: TextStyle(color: NesoColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ahora no', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: NesoColors.primary,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Activar',
              style:
                  TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (wantsBiometrics == true && mounted) {
      final authenticated = await _biometricService.authenticateUser();
      if (authenticated) {
        await SessionService.enableBiometricsWithPassword(cleanPassword);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Registro de Usuario',
            style: TextStyle(color: Colors.white, fontSize: 18)),
        iconTheme: const IconThemeData(color: NesoColors.primary),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Datos Personales y Fiscales',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Información requerida para la generación de contratos de financiamiento y facturación.',
                  style: TextStyle(color: NesoColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 24),
                PersonalInfoSection(
                  firstNameController: _firstNameController,
                  secondNameController: _secondNameController,
                  firstLastNameController: _firstLastNameController,
                  secondLastNameController: _secondLastNameController,
                  birthDateController: _birthDateController,
                  calculatedAge: _calculatedAge,
                  onSelectBirthDate: () => _selectBirthDate(context),
                ),
                const SizedBox(height: 24),
                IdentitySection(
                  docType: _docType,
                  docNumberController: _docNumberController,
                  onDocTypeChanged: (newValue) {
                    setState(() {
                      _docType = newValue!;
                      _docNumberController.clear();
                    });
                  },
                ),
                const SizedBox(height: 24),
                WhatsappVerificationWidget(
                  whatsappController: _whatsappController,
                  onVerificationChanged: (verified) {
                    setState(() {
                      _isPhoneVerified = verified;
                    });
                  },
                ),
                const SizedBox(height: 28),
                FiscalAddressSection(
                  stateController: _stateController,
                  municipalityController: _municipalityController,
                  cityController: _cityController,
                  zipController: _zipController,
                  streetController: _streetController,
                ),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: NesoColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isLoading
                        ? null
                        : () async {
                            if (_selectedBirthDate == null ||
                                _calculatedAge == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Por favor, selecciona tu fecha de nacimiento.')),
                              );
                              return;
                            }

                            if (_calculatedAge! < 18) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Debes ser mayor de 18 años para registrarte en NESO.')),
                              );
                              return;
                            }

                            if (!_isPhoneVerified) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Debes verificar tu número de WhatsApp antes de finalizar.')),
                              );
                              return;
                            }

                            if (_formKey.currentState!.validate()) {
                              setState(() => _isLoading = true);

                              try {
                                final cleanPassword =
                                    (widget.password ?? '').trim();
                                String rawPhone =
                                    _whatsappController.text.trim();
                                String cleanDigits =
                                    rawPhone.replaceAll(RegExp(r'\D'), '');
                                if (cleanDigits.startsWith('0') &&
                                    cleanDigits.length > 10) {
                                  cleanDigits = cleanDigits.substring(1);
                                }
                                if (!cleanDigits.startsWith('58')) {
                                  cleanDigits = "58$cleanDigits";
                                }
                                final formattedWhatsapp = "+$cleanDigits";

                                await _userRepository
                                    .saveUserProfile(
                                  email: widget.initialEmail,
                                  password: cleanPassword,
                                  firstName: _firstNameController.text,
                                  secondName: _secondNameController.text,
                                  firstLastName: _firstLastNameController.text,
                                  secondLastName:
                                      _secondLastNameController.text,
                                  birthDate: _selectedBirthDate!,
                                  age: _calculatedAge!,
                                  docType: _docType,
                                  docNumber: _docNumberController.text,
                                  whatsappNumber: formattedWhatsapp,
                                  state: _stateController.text,
                                  municipality: _municipalityController.text,
                                  city: _cityController.text,
                                  zipCode: _zipController.text,
                                  street: _streetController.text,
                                )
                                    .timeout(
                                  const Duration(seconds: 10),
                                  onTimeout: () {
                                    throw Exception(
                                        'La conexión con la base de datos tardó demasiado.');
                                  },
                                );

                                final fullName =
                                    "${_firstNameController.text.trim()} ${_firstLastNameController.text.trim()}"
                                        .trim();
                                final hasEmail = widget.initialEmail != null &&
                                    widget.initialEmail!.trim().isNotEmpty;
                                final displayContact = hasEmail
                                    ? widget.initialEmail!.trim().toLowerCase()
                                    : formattedWhatsapp;
                                final authEmail = _userRepository.resolveAuthEmail(
                                  email: widget.initialEmail,
                                  whatsappNumber: formattedWhatsapp,
                                );

                                await SessionService.saveSession(
                                  name: fullName,
                                  email: displayContact,
                                  authEmail: authEmail,
                                  password: cleanPassword,
                                );

                                final registeredUid =
                                    FirebaseAuth.instance.currentUser?.uid;
                                if (registeredUid != null) {
                                  await NesoTourStorage
                                      .markEligibleAfterRegistration(
                                          registeredUid);
                                }

                                if (mounted) {
                                  setState(() => _isLoading = false);
                                  await _offerBiometricSetup(cleanPassword);
                                }

                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          '¡Perfil fiscal y cuenta guardados con éxito!'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );

                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            const MainScreen()),
                                    (route) => false,
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  setState(() => _isLoading = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'No se pudo guardar el registro: ${e.toString().replaceAll('Exception: ', '')}'),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                }
                              }
                            }
                          },
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.black, strokeWidth: 2.5),
                          )
                        : const Text(
                            'Finalizar y Guardar Perfil',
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
      ),
    );
  }
}
