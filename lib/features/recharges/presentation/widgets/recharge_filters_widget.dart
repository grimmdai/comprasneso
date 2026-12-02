import 'dart:async';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class _RechargeBannerSlide {
  final String badge;
  final String title;
  final String priceOrValue;
  final String subtitle;

  const _RechargeBannerSlide({
    required this.badge,
    required this.title,
    required this.priceOrValue,
    required this.subtitle,
  });
}

class RechargeCategoryChips extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  const RechargeCategoryChips({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (_) => onCategorySelected(category),
              selectedColor: NesoColors.primary,
              backgroundColor: NesoColors.surface,
              labelStyle: TextStyle(
                color: isSelected ? Colors.black : NesoColors.textLight,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          );
        },
      ),
    );
  }
}

class RechargeInfoBanner extends StatefulWidget {
  final double bcvRate;

  const RechargeInfoBanner({super.key, required this.bcvRate});

  @override
  State<RechargeInfoBanner> createState() => _RechargeInfoBannerState();
}

class _RechargeInfoBannerState extends State<RechargeInfoBanner> {
  final PageController _pageController = PageController();
  Timer? _autoSlideTimer;
  int _currentPage = 0;
  bool _isAutoScrolling = false;

  @override
  void initState() {
    super.initState();
    _resetAutoSlideTimer();
  }

  void _resetAutoSlideTimer() {
    _autoSlideTimer?.cancel();
    final total = _slides.length;
    if (total <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % total;
      _isAutoScrolling = true;
      _pageController
          .animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeInOutCubic,
          )
          .whenComplete(() {
        _isAutoScrolling = false;
      });
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  List<_RechargeBannerSlide> get _slides => [
        _RechargeBannerSlide(
          badge: 'TASA BCV',
          title: 'Tasa Oficial del Día',
          priceOrValue: 'Bs. ${widget.bcvRate.toStringAsFixed(2)}',
          subtitle: 'Actualizada automáticamente al día',
        ),
        const _RechargeBannerSlide(
          badge: 'RECARGAS 24/7',
          title: 'Juegos, Pines & Saldo',
          priceOrValue: 'Entrega Rápida',
          subtitle: 'Acredita directo a tu ID o cuenta',
        ),
        const _RechargeBannerSlide(
          badge: 'MÉTODOS NESO',
          title: 'Saldo NESO o Pago Móvil',
          priceOrValue: 'Sin Recarga Previa',
          subtitle: 'Usa tu wallet o reporta tu pago',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    final safeIndex = _currentPage.clamp(0, slides.length - 1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Container(
        height: 84,
        decoration: BoxDecoration(
          color: NesoColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: NesoColors.primary.withOpacity(0.35),
            width: 1.2,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Listener(
                onPointerDown: (_) => _resetAutoSlideTimer(),
                onPointerMove: (_) => _resetAutoSlideTimer(),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (!_isAutoScrolling &&
                        (notification is ScrollStartNotification ||
                            notification is UserScrollNotification)) {
                      _resetAutoSlideTimer();
                    }
                    return false;
                  },
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: slides.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                      if (!_isAutoScrolling) {
                        _resetAutoSlideTimer();
                      }
                    },
                    itemBuilder: (context, index) {
                      final slide = slides[index];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: NesoColors.primary.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    slide.badge,
                                    style: const TextStyle(
                                      color: NesoColors.primary,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                Text(
                                  slide.priceOrValue,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: NesoColors.primary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              slide.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: NesoColors.textLight,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              slide.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: NesoColors.textMuted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (index) {
                  final active = index == safeIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: active ? 14 : 5,
                    height: 4,
                    decoration: BoxDecoration(
                      color: active ? NesoColors.primary : Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
