import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';
import '../data/recharge_catalog_data.dart';
import 'widgets/steam_custom_game_widget.dart';
import 'recharge_checkout_screen.dart';

class RechargePackagesScreen extends StatefulWidget {
  final RechargeService service;

  const RechargePackagesScreen({super.key, required this.service});

  @override
  State<RechargePackagesScreen> createState() => _RechargePackagesScreenState();
}

class _RechargePackagesScreenState extends State<RechargePackagesScreen> {
  double _bcvRate = 36.5;

  @override
  void initState() {
    super.initState();
    _loadBcvRate();
  }

  Future<void> _loadBcvRate() async {
    final rate = await BcvRateService.fetchBcvRate();
    if (mounted) {
      setState(() {
        _bcvRate = rate;
      });
    }
  }

  bool _isNetworkUrl(String value) {
    final lower = value.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  Widget _buildPackageImage(RechargePackage package) {
    final candidate = package.imageUrl.trim().isNotEmpty
        ? package.imageUrl.trim()
        : widget.service.imageUrl.trim();

    if (candidate.isEmpty) {
      return const Center(
        child: Icon(
          Icons.monetization_on_rounded,
          size: 40,
          color: NesoColors.textMuted,
        ),
      );
    }

    if (_isNetworkUrl(candidate)) {
      return Image.network(
        candidate,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(
            Icons.monetization_on_rounded,
            size: 40,
            color: NesoColors.textMuted,
          ),
        ),
      );
    }

    return Image.asset(
      candidate,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Center(
        child: Icon(
          Icons.monetization_on_rounded,
          size: 40,
          color: NesoColors.textMuted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: NesoColors.textLight,
                      size: 18,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: NesoColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.service.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NesoColors.textLight,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.service.isCustomLink) ...[
                        SteamCustomGameWidget(
                          onProceedToCheckout: (link, basePrice, finalPrice) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RechargeCheckoutScreen(
                                  serviceName: widget.service.name,
                                  packageTitle:
                                      'Juego Steam (\$${basePrice.toStringAsFixed(2)}) - $link',
                                  amountUSD: finalPrice,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (widget.service.packages.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'Este servicio aún no tiene paquetes activos.',
                              style: TextStyle(
                                color: NesoColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: widget.service.packages.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          itemBuilder: (context, index) {
                            final package = widget.service.packages[index];
                            final priceInVES = package.priceUSD * _bcvRate;

                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        RechargeCheckoutScreen(
                                      serviceName: widget.service.name,
                                      packageTitle: package.title,
                                      amountUSD: package.priceUSD,
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: NesoColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(14),
                                        ),
                                        child: _buildPackageImage(package),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(10.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            package.badge.isNotEmpty
                                                ? package.badge.toUpperCase()
                                                : widget.service.name
                                                    .toUpperCase(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: NesoColors.primary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            package.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: NesoColors.textLight,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'REF. ${package.priceUSD.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              color: NesoColors.primary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'Bs. ${priceInVES.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              color: NesoColors.textMuted,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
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
