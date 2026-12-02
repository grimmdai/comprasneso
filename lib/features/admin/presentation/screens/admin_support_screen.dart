import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_support_service.dart';
import '../widgets/admin_support_chats_list.dart';

class AdminSupportScreen extends StatelessWidget {
  final AdminSupportService supportService;

  const AdminSupportScreen({
    super.key,
    required this.supportService,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ATENCIÓN AL CLIENTE · NESO',
                style: TextStyle(
                  color: NesoColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Soporte In-App',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              AdminSupportChatsList(supportService: supportService),
            ],
          ),
        ),
      ),
    );
  }
}
