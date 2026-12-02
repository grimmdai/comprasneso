import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class CatalogEmptyState extends StatelessWidget {
  final String searchQuery;
  final VoidCallback onResetFilters;
  final ValueChanged<String> onQuickSuggestionTap;

  const CatalogEmptyState({
    super.key,
    required this.searchQuery,
    required this.onResetFilters,
    required this.onQuickSuggestionTap,
  });

  static const List<String> _suggestions = [
    'Todos',
    'Smartphones',
    'Tablets',
    'Apple',
    'M4',
    '256GB',
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, size: 48, color: NesoColors.textMuted),
            const SizedBox(height: 12),
            Text(
              searchQuery.isNotEmpty
                  ? 'No encontramos resultados para "$searchQuery"'
                  : 'No hay equipos con esos filtros',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: NesoColors.textLight,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Prueba con otra palabra clave o toca una sugerencia rápida:',
              textAlign: TextAlign.center,
              style: TextStyle(color: NesoColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestions.map((item) {
                return ActionChip(
                  label: Text(item),
                  backgroundColor: NesoColors.surface,
                  labelStyle: const TextStyle(color: NesoColors.textLight, fontSize: 12),
                  onPressed: () => onQuickSuggestionTap(item),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onResetFilters,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Restablecer filtros'),
              style: ElevatedButton.styleFrom(
                backgroundColor: NesoColors.primary,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
