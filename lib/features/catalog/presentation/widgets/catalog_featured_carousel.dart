import 'dart:async';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/models/product_group_model.dart';
import '../../data/ipad_name_formatter.dart';
import '../../data/product_grouper_service.dart';

class CatalogFeaturedCarousel extends StatefulWidget {
  final List<Product> featuredProducts;
  final List<ProductGroup> allGroups;
  final ValueChanged<ProductGroup> onGroupTap;

  const CatalogFeaturedCarousel({
    super.key,
    required this.featuredProducts,
    required this.allGroups,
    required this.onGroupTap,
  });

  @override
  State<CatalogFeaturedCarousel> createState() =>
      _CatalogFeaturedCarouselState();
}

class _CatalogFeaturedCarouselState extends State<CatalogFeaturedCarousel> {
  final PageController _pageController = PageController();
  Timer? _autoSlideTimer;
  int _currentPage = 0;
  int _itemCount = 0;
  bool _isAutoScrolling = false;

  @override
  void initState() {
    super.initState();
    _resetAutoSlideTimer();
  }

  void _resetAutoSlideTimer() {
    _autoSlideTimer?.cancel();
    if (_itemCount <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients || _itemCount <= 1) return;

      final nextPage = (_currentPage + 1) % _itemCount;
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

  ProductGroup _resolveGroupForFeatured(Product product) {
    final baseName = ProductGrouperService.extractBaseName(product.name);
    for (final group in widget.allGroups) {
      if (group.baseName.toLowerCase() == baseName.toLowerCase()) {
        return group;
      }
    }
    return ProductGroup(
      baseName: IpadNameFormatter.formatCommercialName(product.name),
      brand: product.brand,
      category: product.category,
      imageUrl: product.imageUrl,
      variants: [product],
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.featuredProducts
        .where((p) => p.name.trim().isNotEmpty && p.priceUSD > 0)
        .toList();

    if (items.isEmpty) {
      _itemCount = 0;
      _autoSlideTimer?.cancel();
      return const SizedBox.shrink();
    }

    if (_itemCount != items.length) {
      _itemCount = items.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _resetAutoSlideTimer();
      });
    }

    final safeIndex = _currentPage.clamp(0, items.length - 1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Container(
        height: 156,
        decoration: BoxDecoration(
          color: NesoColors.surface,
          borderRadius: BorderRadius.circular(18),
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
                    itemCount: items.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                      if (!_isAutoScrolling) {
                        _resetAutoSlideTimer();
                      }
                    },
                    itemBuilder: (context, index) {
                      final product = items[index];
                      final title = IpadNameFormatter.formatCommercialName(
                        product.name.trim(),
                      );
                      final monthlyRef = product.priceUSD / 12;

                      return InkWell(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                        onTap: () {
                          _resetAutoSlideTimer();
                          widget.onGroupTap(_resolveGroupForFeatured(product));
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                          child: Row(
                            children: [
                              Container(
                                width: 96,
                                height: double.infinity,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: product.imageUrl.trim().isNotEmpty
                                    ? Image.network(
                                        product.imageUrl.trim(),
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.devices_rounded,
                                          color: Colors.black54,
                                          size: 32,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.devices_rounded,
                                        color: Colors.black54,
                                        size: 32,
                                      ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            NesoColors.primary.withOpacity(0.16),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.auto_awesome_rounded,
                                            size: 11,
                                            color: NesoColors.primary,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'DESTACADO',
                                            style: TextStyle(
                                              color: NesoColors.primary,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: NesoColors.textLight,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        height: 1.18,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'REF. ${product.priceUSD.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: NesoColors.primary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      '12 cuotas desde REF. ${monthlyRef.toStringAsFixed(2)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: NesoColors.textMuted,
                                        fontSize: 10.5,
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
                ),
              ),
            ),
            if (items.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 9, top: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(items.length, (index) {
                    final active = index == safeIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: active ? NesoColors.primary : Colors.white24,
                        borderRadius: BorderRadius.circular(6),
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
