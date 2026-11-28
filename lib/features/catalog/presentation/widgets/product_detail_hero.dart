import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'neso_glass_card.dart';
import 'bcv_rate_chip.dart';

class ProductDetailHero extends StatefulWidget {
  final String primaryImageUrl;
  final List<String> carouselUrls;
  final VoidCallback? onImageTap;

  const ProductDetailHero({
    super.key,
    required this.primaryImageUrl,
    this.carouselUrls = const [],
    this.onImageTap,
  });

  @override
  State<ProductDetailHero> createState() => _ProductDetailHeroState();
}

class _ProductDetailHeroState extends State<ProductDetailHero> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  List<String> get _images {
    final main = widget.primaryImageUrl.trim();
    final extras = widget.carouselUrls
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty && u != main);
    final combined = <String>[
      if (main.isNotEmpty) main,
      ...extras,
    ];
    return combined.toSet().toList();
  }

  @override
  void didUpdateWidget(covariant ProductDetailHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.primaryImageUrl != widget.primaryImageUrl ||
        oldWidget.carouselUrls.join(',') != widget.carouselUrls.join(',')) {
      _currentIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final hasMultiple = images.length > 1;

    return NesoGlassCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (hasMultiple)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withOpacity(0.14)),
                  ),
                  child: Text(
                    '${_currentIndex + 1} / ${images.length}',
                    style: const TextStyle(
                      color: NesoColors.textLight,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              const BcvRateChip(),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 204,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: images.isEmpty
                  ? const Center(
                      child: Icon(
                        Icons.devices_rounded,
                        size: 56,
                        color: Colors.black54,
                      ),
                    )
                  : PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (index) {
                        setState(() => _currentIndex = index);
                      },
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: widget.onImageTap,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Image.network(
                              images[index],
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.devices_rounded,
                                size: 56,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          if (hasMultiple) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(images.length, (index) {
                final active = index == _currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: active ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: active
                        ? NesoColors.primary
                        : Colors.white.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}
