import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/models/product_group_model.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';
import '../data/payment_schedule_helper.dart';
import '../data/product_grouper_service.dart';
import 'contract_checkout_screen.dart';
import 'contract_sign_screen.dart';
import 'widgets/floating_order_top_bar.dart';
import 'widgets/order_option_pill.dart';
import 'widgets/product_detail_hero.dart';
import 'widgets/order_plan_summary_card.dart';
import 'widgets/order_bottom_cta_bar.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductGroup group;

  const ProductDetailScreen({super.key, required this.group});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  double _activeBcvRate = 36.5;

  late Product _selectedVariant;
  ProductColorOption? _selectedColor;
  int _selectedInstallments = 0; // 0 = Contado, 3, 6, 9, 12 cuotas
  String _frequency = 'Quincenal';
  final List<int> _installmentOptions = [0, 3, 6, 9, 12];

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.group.variants.first;
    _selectedColor = _resolveInitialColor(_selectedVariant);
    _loadBcvRate();
  }

  Future<void> _loadBcvRate() async {
    final rate = await BcvRateService.fetchBcvRate();
    if (!mounted || rate <= 0) return;
    setState(() => _activeBcvRate = rate);
  }

  List<ProductColorOption> _colorsForVariant(Product variant) {
    if (variant.colors.isNotEmpty) return variant.colors;
    for (final v in widget.group.variants) {
      if (v.colors.isNotEmpty) return v.colors;
    }
    return const [];
  }

  ProductColorOption? _resolveInitialColor(Product variant) {
    final colors = _colorsForVariant(variant);
    if (colors.isEmpty) return null;
    if (_selectedColor != null) {
      final match = colors.where(
        (c) => c.name.toLowerCase() == _selectedColor!.name.toLowerCase(),
      );
      if (match.isNotEmpty) return match.first;
    }
    return colors.first;
  }

  Color _parseHexColor(String hex) {
    final cleaned = hex.trim().replaceFirst('#', '');
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) return Color(value);
    }
    return NesoColors.primary;
  }

  String _resolveVariantLabel(Product variant) {
    final extracted = ProductGrouperService.extractVariantLabel(
      variant,
      widget.group.baseName,
    );
    return ProductTitleFormatter.cleanVariantLabel(extracted);
  }

  String _composeEffectiveVariantLabel(String baseVariantLabel) {
    final colorName = _selectedColor?.name.trim() ?? '';
    if (colorName.isEmpty) return baseVariantLabel;
    if (baseVariantLabel.isEmpty ||
        baseVariantLabel.toLowerCase() == 'estándar') {
      return colorName;
    }
    return '$baseVariantLabel · $colorName';
  }

  Future<void> _openContractFlow(String variantLabel, double amount) async {
    final latestRate = await BcvRateService.fetchBcvRate();
    final rateToUse = latestRate > 0 ? latestRate : _activeBcvRate;
    if (mounted && rateToUse != _activeBcvRate) {
      setState(() => _activeBcvRate = rateToUse);
    }

    if (_selectedInstallments == 0) {
      final totalUSD = _selectedVariant.priceUSD;
      final totalVES = totalUSD * rateToUse;

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ContractCheckoutScreen(
            product: _selectedVariant,
            variantLabel: variantLabel,
            installments: 0,
            installmentAmount: 0,
            paymentFrequency: 'Contado',
            amountUSD: totalUSD,
            amountVES: totalVES,
            bcvRate: rateToUse,
            signatureStrokes: const [],
          ),
        ),
      );
      return;
    }

    if (!mounted) return;
    final signed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ContractSignScreen(
          product: _selectedVariant,
          variantLabel: variantLabel,
          installments: _selectedInstallments,
          installmentAmount: amount,
          bcvRate: rateToUse,
          paymentFrequency: _frequency,
        ),
      ),
    );

    if (signed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contrato leído, aceptado y firmado.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPrice = _selectedVariant.priceUSD;
    final isAvailable = currentPrice > 0;
    final installmentAmount = PaymentScheduleHelper.unitAmount(
      totalPrice: currentPrice,
      installments: _selectedInstallments,
    );
    final cleanBaseName = ProductTitleFormatter.cleanBaseName(
      widget.group.baseName,
      fallback: _selectedVariant.name,
    );
    final variantLabel = _resolveVariantLabel(_selectedVariant);
    final effectiveVariantLabel = _composeEffectiveVariantLabel(variantLabel);
    final availableColors = _colorsForVariant(_selectedVariant);
    final colorImages = _selectedColor?.images ?? const <String>[];
    final heroPrimaryImage = colorImages.isNotEmpty
        ? colorImages.first
        : _selectedVariant.imageUrl;
    final heroCarouselUrls = colorImages.isNotEmpty
        ? colorImages
        : _selectedVariant.carouselImages;

    final topInset = MediaQuery.of(context).padding.top;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: NesoColors.background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              topInset + 64,
              16,
              bottomInset + 96,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductDetailHero(
                  primaryImageUrl: heroPrimaryImage,
                  carouselUrls: heroCarouselUrls,
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      isAvailable
                          ? 'REF. ${currentPrice.toStringAsFixed(2)}'
                          : 'AGOTADO',
                      style: TextStyle(
                        color: isAvailable
                            ? NesoColors.primary
                            : Colors.redAccent,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (isAvailable && effectiveVariantLabel != 'Estándar') ...[
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          effectiveVariantLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            color: NesoColors.textMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                if (widget.group.hasMultipleVariants) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Versión / Capacidad',
                    style: TextStyle(
                      color: NesoColors.textLight,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.group.variants.map((variant) {
                      final label = _resolveVariantLabel(variant);
                      return OrderOptionPill(
                        label: label,
                        selected: variant.id == _selectedVariant.id,
                        onTap: () => setState(() {
                          _selectedVariant = variant;
                          _selectedColor = _resolveInitialColor(variant);
                        }),
                      );
                    }).toList(),
                  ),
                ],

                if (availableColors.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Text(
                        'Color',
                        style: TextStyle(
                          color: NesoColors.textLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      if (_selectedColor != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          _selectedColor!.name,
                          style: const TextStyle(
                            color: NesoColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableColors.map((colorOption) {
                      final isSelected =
                          _selectedColor?.name.toLowerCase() ==
                              colorOption.name.toLowerCase();
                      final swatchColor = _parseHexColor(colorOption.hex);
                      final luminance = swatchColor.computeLuminance();
                      final isVeryDark = luminance < 0.08;

                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedColor = colorOption),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? NesoColors.primary
                                : NesoColors.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isSelected
                                  ? NesoColors.primary
                                  : Colors.white.withValues(alpha: 0.12),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: swatchColor,
                                  shape: BoxShape.circle,
                                  border: isSelected && isVeryDark
                                      ? Border.all(
                                          color: Colors.black.withValues(
                                            alpha: 0.35,
                                          ),
                                          width: 1,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                colorOption.name,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.black
                                      : NesoColors.textLight,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                const SizedBox(height: 20),
                const Text(
                  'Modalidad de pago',
                  style: TextStyle(
                    color: NesoColors.textLight,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _installmentOptions.map((months) {
                    return OrderOptionPill(
                      label: months == 0 ? 'Contado' : '$months Cuotas',
                      caption: months == 0
                          ? 'Pago único'
                          : 'Inicial + $months',
                      selected: _selectedInstallments == months,
                      onTap: () =>
                          setState(() => _selectedInstallments = months),
                    );
                  }).toList(),
                ),

                if (_selectedInstallments > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: ['Quincenal', 'Mensual'].map((freq) {
                        final active = _frequency == freq;
                        return GestureDetector(
                          onTap: () => setState(() => _frequency = freq),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? NesoColors.primary.withValues(alpha: 0.22)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: active
                                    ? NesoColors.primary.withValues(alpha: 0.7)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Text(
                              freq,
                              style: TextStyle(
                                color: active
                                    ? NesoColors.primary
                                    : NesoColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                OrderPlanSummaryCard(
                  isAvailable: isAvailable,
                  currentPrice: currentPrice,
                  installments: _selectedInstallments,
                  frequency: _frequency,
                  installmentAmount: installmentAmount,
                ),

                if (_selectedVariant.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Especificaciones',
                    style: TextStyle(
                      color: NesoColors.textLight,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _selectedVariant.description.trim(),
                    style: const TextStyle(
                      color: NesoColors.textMuted,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FloatingOrderTopBar(
              brand: widget.group.brand,
              title: cleanBaseName,
              onBack: () => Navigator.pop(context),
            ),
          ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: OrderBottomCtaBar(
              isAvailable: isAvailable,
              installments: _selectedInstallments,
              frequency: _frequency,
              displayAmount: installmentAmount,
              onPressed: () =>
                  _openContractFlow(effectiveVariantLabel, installmentAmount),
            ),
          ),
        ],
      ),
    );
  }
}
