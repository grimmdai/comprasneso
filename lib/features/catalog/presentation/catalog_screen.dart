import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/models/product_group_model.dart';
import 'package:comprasneso/core/tour/neso_tour_keys.dart';
import '../data/catalog_repository.dart';
import '../data/product_grouper_service.dart';
import '../data/catalog_filter_service.dart';
import 'widgets/catalog_search_bar.dart';
import 'widgets/catalog_header_filters.dart';
import 'widgets/catalog_featured_carousel.dart';
import 'widgets/catalog_compare_sheet.dart';
import 'widgets/catalog_empty_state.dart';
import 'widgets/product_grid_card.dart';
import 'product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  final NesoTourKeys? tourKeys;

  const CatalogScreen({super.key, this.tourKeys});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen>
    with AutomaticKeepAliveClientMixin {
  final CatalogRepository _catalogRepository = CatalogRepository();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final Stream<List<Product>> _productsStream;
  late final Stream<List<Product>> _featuredStream;

  String selectedFilter = 'Todos';
  PriceBracket selectedPriceBracket = PriceBracket.all;
  String searchQuery = '';

  final List<ProductGroup> _compareSelection = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _productsStream = _catalogRepository.getProductsStream();
    _featuredStream = _catalogRepository.getFeaturedProductsStream();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _preserveScrollOffset(double? offset) {
    if (offset == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (!position.hasContentDimensions) return;
      final target = offset.clamp(0.0, position.maxScrollExtent);
      if ((position.pixels - target).abs() > 0.5) {
        _scrollController.jumpTo(target);
      }
    });
  }

  void _resetAllFilters() {
    _searchController.clear();
    setState(() {
      selectedFilter = 'Todos';
      selectedPriceBracket = PriceBracket.all;
      searchQuery = '';
    });
  }

  void _applyQuickSuggestion(String suggestion) {
    const knownFilters = [
      'Todos',
      'Smartphones',
      'Tablets',
      'Apple',
      'Samsung',
      'Google',
      'Xiaomi',
      'Gaming',
      'Accesorios',
    ];

    if (knownFilters.contains(suggestion)) {
      _searchController.clear();
      setState(() {
        selectedFilter = suggestion;
        searchQuery = '';
      });
    } else {
      _searchController.text = suggestion;
      setState(() {
        selectedFilter = 'Todos';
        searchQuery = suggestion;
      });
    }
  }

  void _toggleCompareGroup(ProductGroup group) {
    final double? currentOffset =
        _scrollController.hasClients ? _scrollController.offset : null;

    setState(() {
      final existingIndex = _compareSelection
          .indexWhere((item) => item.baseName == group.baseName);
      if (existingIndex != -1) {
        _compareSelection.removeAt(existingIndex);
      } else {
        if (_compareSelection.length >= 2) {
          _compareSelection.removeAt(0);
        }
        _compareSelection.add(group);
      }
    });

    _preserveScrollOffset(currentOffset);
  }

  void _openCompareSheet() {
    if (_compareSelection.length < 2) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => CatalogCompareSheet(
        firstGroup: _compareSelection[0],
        secondGroup: _compareSelection[1],
        onSelectGroup: (group) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductDetailScreen(group: group),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: NesoColors.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            StreamBuilder<List<Product>>(
              stream: _productsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: NesoColors.primary),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay productos sincronizados todavía.',
                      style: TextStyle(color: NesoColors.textMuted),
                    ),
                  );
                }

                final groupedProducts =
                    ProductGrouperService.groupProducts(snapshot.data!);

                final bool showFeatured = searchQuery.trim().isEmpty &&
                    selectedFilter == 'Todos' &&
                    selectedPriceBracket == PriceBracket.all;

                final filteredGroups = CatalogFilterService.filterGroups(
                  groups: groupedProducts,
                  selectedFilter: selectedFilter,
                  priceBracket: selectedPriceBracket,
                  searchQuery: searchQuery,
                );

                return CustomScrollView(
                  key: const PageStorageKey<String>('neso_catalog_scroll'),
                  controller: _scrollController,
                  slivers: [
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 68),
                    ),
                    SliverToBoxAdapter(
                      child: Container(
                        key: widget.tourKeys?.catalogOverview,
                        child: CatalogHeaderFilters(
                          selectedFilter: selectedFilter,
                          onFilterSelected: (filter) {
                            setState(() {
                              selectedFilter = filter;
                            });
                          },
                          selectedPriceBracket: selectedPriceBracket,
                          onPriceBracketSelected: (bracket) {
                            setState(() {
                              selectedPriceBracket = bracket;
                            });
                          },
                        ),
                      ),
                    ),
                    if (showFeatured)
                      SliverToBoxAdapter(
                        child: StreamBuilder<List<Product>>(
                          stream: _featuredStream,
                          builder: (context, featuredSnap) {
                            final featured = featuredSnap.data ?? const [];
                            return CatalogFeaturedCarousel(
                              featuredProducts: featured,
                              allGroups: groupedProducts,
                              onGroupTap: (group) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ProductDetailScreen(group: group),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    if (filteredGroups.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: CatalogEmptyState(
                          searchQuery: searchQuery,
                          onResetFilters: _resetAllFilters,
                          onQuickSuggestionTap: _applyQuickSuggestion,
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 165),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.70,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final group = filteredGroups[index];
                              final isCompared = _compareSelection.any(
                                (item) => item.baseName == group.baseName,
                              );

                              return GestureDetector(
                                key: index == 0
                                    ? widget.tourKeys?.firstCatalogCard
                                    : null,
                                onLongPress: () => _toggleCompareGroup(group),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: isCompared
                                        ? Border.all(
                                            color: NesoColors.primary,
                                            width: 2,
                                          )
                                        : null,
                                  ),
                                  child: ProductGridCard(
                                    group: group,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ProductDetailScreen(group: group),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                            childCount: filteredGroups.length,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: CatalogSearchBar(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                onClear: () {
                  _searchController.clear();
                  setState(() {
                    searchQuery = '';
                  });
                },
              ),
            ),
            if (_compareSelection.isNotEmpty)
              Positioned(
                left: 24,
                right: 24,
                bottom: 96,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                          color: const Color(0xFF2A2A2A).withOpacity(0.75),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _compareSelection.length == 1
                                  ? 'VS: ${_compareSelection.first.baseName}'
                                  : '${_compareSelection[0].baseName} vs ${_compareSelection[1].baseName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: NesoColors.textLight,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_compareSelection.length == 2)
                            GestureDetector(
                              onTap: _openCompareSheet,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: NesoColors.primary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Comparar',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: NesoColors.textMuted,
                            ),
                            onPressed: () {
                              final offset = _scrollController.hasClients
                                  ? _scrollController.offset
                                  : null;
                              setState(() => _compareSelection.clear());
                              _preserveScrollOffset(offset);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
