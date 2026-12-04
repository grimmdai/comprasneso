import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/tour/neso_tour_keys.dart';
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';
import '../data/recharge_catalog_data.dart';
import 'widgets/service_card_widget.dart';
import 'widgets/recharge_filters_widget.dart';
import 'widgets/recharge_search_bar.dart';
import 'recharge_packages_screen.dart';

class RechargesScreen extends StatefulWidget {
  final NesoTourKeys? tourKeys;

  const RechargesScreen({super.key, this.tourKeys});

  @override
  State<RechargesScreen> createState() => _RechargesScreenState();
}

class _RechargesScreenState extends State<RechargesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _searchQuery = '';
  String _selectedCategory = 'Todos';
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

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            StreamBuilder<List<RechargeService>>(
              stream: RechargeCatalogData.watchServices(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: NesoColors.primary),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error cargando recargas: ${snapshot.error}',
                      style:
                          const TextStyle(color: Colors.redAccent, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final allServices = snapshot.data ?? const <RechargeService>[];
                final categories = <String>{
                  'Todos',
                  ...allServices
                      .map((s) => s.category)
                      .where((c) => c.trim().isNotEmpty),
                }.toList();

                final activeCategory = categories.contains(_selectedCategory)
                    ? _selectedCategory
                    : 'Todos';

                final filteredServices = allServices.where((service) {
                  final matchesSearch = service.name
                      .toLowerCase()
                      .contains(_searchQuery.trim().toLowerCase());
                  final matchesCategory = activeCategory == 'Todos' ||
                      service.category == activeCategory;
                  return matchesSearch && matchesCategory;
                }).toList();

                return CustomScrollView(
                  key: const PageStorageKey<String>('neso_recharges_scroll'),
                  controller: _scrollController,
                  slivers: [
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 60),
                    ),
                    SliverToBoxAdapter(
                      child: Column(
                        key: widget.tourKeys?.rechargesOverview,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RechargeCategoryChips(
                            categories: categories,
                            selectedCategory: activeCategory,
                            onCategorySelected: (category) {
                              setState(() => _selectedCategory = category);
                            },
                          ),
                          RechargeInfoBanner(bcvRate: _bcvRate),
                        ],
                      ),
                    ),
                    if (filteredServices.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                color: Colors.grey,
                                size: 48,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                allServices.isEmpty
                                    ? 'No hay servicios sincronizados aún'
                                    : 'No hay servicios para "$_searchQuery"',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 165),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            mainAxisExtent: 235,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final service = filteredServices[index];
                              return ServiceCardWidget(
                                service: service,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          RechargePackagesScreen(
                                        service: service,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                            childCount: filteredServices.length,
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
              child: RechargeSearchBar(
                controller: _searchController,
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
                onClear: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
