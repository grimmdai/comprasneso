import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

enum PriceBracket { all, under300, mid300To700, over700 }

class CatalogHeaderFilters extends StatelessWidget {
  final String selectedFilter;
  final ValueChanged<String> onFilterSelected;
  final PriceBracket selectedPriceBracket;
  final ValueChanged<PriceBracket> onPriceBracketSelected;

  const CatalogHeaderFilters({
    super.key,
    required this.selectedFilter,
    required this.onFilterSelected,
    this.selectedPriceBracket = PriceBracket.all,
    required this.onPriceBracketSelected,
  });

  final List<String> filters = const [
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

  String _priceBracketLabel(PriceBracket bracket) {
    switch (bracket) {
      case PriceBracket.all:
        return 'Cualquier REF.';
      case PriceBracket.under300:
        return 'Hasta \$300';
      case PriceBracket.mid300To700:
        return '\$300 - \$700';
      case PriceBracket.over700:
        return '\$700+';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            children: filters.map((filter) {
              final bool isSelected = selectedFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(filter),
                  selected: isSelected,
                  onSelected: (_) => onFilterSelected(filter),
                  selectedColor: NesoColors.primary,
                  backgroundColor: NesoColors.surface,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : NesoColors.textLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: PriceBracket.values.map((bracket) {
                final bool active = bracket == selectedPriceBracket;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () => onPriceBracketSelected(bracket),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: active
                            ? NesoColors.primary.withOpacity(0.18)
                            : NesoColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active ? NesoColors.primary : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        _priceBracketLabel(bracket),
                        style: TextStyle(
                          color: active ? NesoColors.primary : NesoColors.textMuted,
                          fontSize: 11,
                          fontWeight: active ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}
