import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/tour/neso_tour_keys.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';
import 'package:comprasneso/features/profile/presentation/profile_screen.dart';
import '../data/wallet_service.dart';
import 'widgets/balance_card_widget.dart';
import 'widgets/payment_dates_slider_widget.dart';
import 'widgets/wallet_sections_row_widget.dart';
import 'widgets/wallet_management_actions_widget.dart';
import 'client_support_tickets_screen.dart';
import 'gaming_accounts_screen.dart';
import 'payment_methods_screen.dart';
import 'shipping_addresses_screen.dart';
import 'wallet_recharge_screen.dart';

class WalletScreen extends StatefulWidget {
  final NesoTourKeys? tourKeys;

  const WalletScreen({super.key, this.tourKeys});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final WalletService _walletService = WalletService();
  final ScrollController _scrollController = ScrollController();

  String _userName = 'Usuario';
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadHeaderUserData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  ImageProvider? _getAvatarImage(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('data:image')) {
      try {
        final base64String = url.contains(',') ? url.split(',').last : url;
        return MemoryImage(base64Decode(base64String));
      } catch (_) {
        return null;
      }
    }
    return NetworkImage(url);
  }

  Future<void> _loadHeaderUserData() async {
    String rawName = '';
    String? photo;
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          final data = doc.data();
          final firstName = (data?['firstName'] ?? '').toString().trim();
          final firstLastName =
              (data?['firstLastName'] ?? '').toString().trim();

          if (firstName.isNotEmpty) {
            rawName = firstLastName.isNotEmpty
                ? '$firstName $firstLastName'
                : firstName;
          } else {
            rawName = data?['name']?.toString() ??
                data?['fullName']?.toString() ??
                user.displayName ??
                '';
          }
          photo = data?['photoUrl']?.toString() ?? user.photoURL;
        }
      } catch (_) {}
    }

    if (rawName.isEmpty) {
      final savedSession = await SessionService.getSavedSession();
      if (savedSession != null) {
        rawName = savedSession['name']?.toString() ?? '';
        photo ??= savedSession['photoUrl']?.toString();
      }
    }

    if (mounted) {
      setState(() {
        _userName = rawName.isNotEmpty ? rawName : 'Usuario';
        if (photo != null) _photoUrl = photo;
      });
    }
  }

  void _navigateToRecharge() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const WalletRechargeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: StreamBuilder<DocumentSnapshot>(
        stream: _walletService.getUserWalletStream(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: NesoColors.primary),
            );
          }

          final userData =
              (userSnapshot.data?.data() as Map<String, dynamic>?) ?? {};
          final double balance = (userData['balance'] ?? 0.0).toDouble();

          return SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 0.0),
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    InkWell(
                      key: widget.tourKeys?.profileHeader,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const ProfileScreen()),
                        );
                        _loadHeaderUserData();
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: NesoColors.surface,
                              backgroundImage: _getAvatarImage(_photoUrl),
                              child: _photoUrl == null || _photoUrl!.isEmpty
                                  ? Text(
                                      _userName.isNotEmpty
                                          ? _userName[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                          color: NesoColors.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _userName,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.keyboard_arrow_down_rounded,
                                color: NesoColors.primary, size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    BalanceCardWidget(
                      balance: balance,
                      onTopUpTap: _navigateToRecharge,
                    ),
                    const SizedBox(height: 16),
                    const PaymentDatesSliderWidget(),
                    const SizedBox(height: 18),
                    WalletSectionsRowWidget(
                      key: widget.tourKeys?.contractsAndTxRow,
                    ),
                    const SizedBox(height: 18),
                    WalletManagementActionsWidget(
                      gamingAccountsKey: widget.tourKeys?.gamingAccountsAction,
                      paymentMethodsKey: widget.tourKeys?.paymentMethodsAction,
                      shippingAddressesKey:
                          widget.tourKeys?.shippingAddressesAction,
                      supportKey: widget.tourKeys?.supportAction,
                      onGamingAccountsTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  const GamingAccountsScreen()),
                        );
                      },
                      onPaymentMethodsTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  const PaymentMethodsScreen()),
                        );
                      },
                      onShippingAddressesTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  const ShippingAddressesScreen()),
                        );
                      },
                      onSupportTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  const ClientSupportTicketsScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 90),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
