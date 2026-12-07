import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_group_model.dart';
import 'package:comprasneso/core/models/device_spec_model.dart';
import 'package:comprasneso/core/services/device_specs_service.dart';
import 'package:comprasneso/features/catalog/presentation/vs_mode_screen.dart';
import '../../data/ipad_name_formatter.dart';

class CatalogCompareSheet extends StatelessWidget {
  final ProductGroup firstGroup;
  final ProductGroup secondGroup;
  final ValueChanged<ProductGroup> onSelectGroup;
  final List<DeviceSpecModel> availableSpecs;

  const CatalogCompareSheet({
    super.key,
    required this.firstGroup,
    required this.secondGroup,
    required this.onSelectGroup,
    this.availableSpecs = const [],
  });

  String _formatTitle(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return '';
    try {
      final dynamic formatted = (IpadNameFormatter as dynamic).format(trimmed);
      if (formatted is String && formatted.trim().isNotEmpty) {
        return formatted.trim();
      }
    } catch (_) {}
    return trimmed;
  }

  String _inferCategory(ProductGroup group) {
    final text = '${group.category} ${group.baseName}'.toLowerCase();
    if (text.contains('laptop') ||
        text.contains('macbook') ||
        text.contains('notebook')) {
      return 'laptop';
    }
    if (text.contains('pc') ||
        text.contains('desktop') ||
        text.contains('mac mini') ||
        text.contains('imac')) {
      return 'pc';
    }
    if (text.contains('consol') ||
        text.contains('playstation') ||
        text.contains('ps4') ||
        text.contains('ps5') ||
        text.contains('xbox') ||
        text.contains('nintendo') ||
        text.contains('switch')) {
      return 'console';
    }
    return 'phone';
  }

  DeviceSpecModel _fallbackSpec(
    DeviceSpecsService service,
    String modelName,
    ProductGroup group,
  ) {
    return DeviceSpecModel(
      id: service.normalizeModelId(modelName),
      model: modelName,
      category: _inferCategory(group),
      processor: '',
      ram: '',
      display: '',
      camera: '',
      speakers: '',
      battery: '',
      antutuScore: 0,
      geekbenchMulti: 0,
      scores: const DeviceScores(
        performance: 0,
        display: 0,
        camera: 0,
        battery: 0,
        general: 0,
      ),
    );
  }

  double _minPrice(ProductGroup group) {
    final availablePrices = group.variants
        .where((v) => v.priceUSD > 0)
        .map((v) => v.priceUSD)
        .toList();
    if (availablePrices.isNotEmpty) {
      availablePrices.sort();
      return availablePrices.first;
    }
    return 0;
  }

  double _maxPrice(ProductGroup group) {
    final availablePrices = group.variants
        .where((v) => v.priceUSD > 0)
        .map((v) => v.priceUSD)
        .toList();
    if (availablePrices.isNotEmpty) {
      availablePrices.sort();
      return availablePrices.last;
    }
    return 0;
  }

  String _priceRangeText(ProductGroup group) {
    final minP = _minPrice(group);
    final maxP = _maxPrice(group);
    if (minP <= 0) return 'Agotado';
    if ((minP - maxP).abs() < 0.01) {
      return 'REF. ${minP.toStringAsFixed(2)}';
    }
    return 'REF. ${minP.toStringAsFixed(2)} - ${maxP.toStringAsFixed(2)}';
  }

  String _installment12Text(ProductGroup group) {
    final minP = _minPrice(group);
    if (minP <= 0) return 'N/A';
    return 'REF. ${(minP / 12).toStringAsFixed(2)}';
  }

  String _firstImage(ProductGroup group) {
    for (final v in group.variants) {
      if (v.imageUrl.trim().isNotEmpty) return v.imageUrl.trim();
    }
    return '';
  }

  Future<void> _openFullVsMode(BuildContext context) async {
    final service = DeviceSpecsService();
    final leftModelName = _formatTitle(firstGroup.baseName);
    final rightModelName = _formatTitle(secondGroup.baseName);

    final fetchedCatalog = availableSpecs.isNotEmpty
        ? availableSpecs
        : await service.fetchAllSpecs();

    final leftSpec = await service.getSpecByModel(leftModelName) ??
        _fallbackSpec(service, leftModelName, firstGroup);

    final rightSpec = await service.getSpecByModel(rightModelName) ??
        _fallbackSpec(service, rightModelName, secondGroup);

    if (!context.mounted) return;

    final mergedCatalog = <DeviceSpecModel>[
      ...fetchedCatalog,
      if (!fetchedCatalog.any((item) => item.id == leftSpec.id)) leftSpec,
      if (!fetchedCatalog.any((item) => item.id == rightSpec.id)) rightSpec,
    ];

    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VsModeScreen(
          catalogSpecs: mergedCatalog,
          initialLeftModel: leftSpec.model,
          initialRightModel: rightSpec.model,
        ),
      ),
    );
  }

  Widget _buildColumn(BuildContext context, ProductGroup group) {
    final imageUrl = _firstImage(group);
    final availableCount =
        group.variants.where((v) => v.priceUSD > 0).length;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: NesoColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 110,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.devices,
                          color: Colors.black54,
                        ),
                      )
                    : const Icon(Icons.devices, color: Colors.black54),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              group.brand.toUpperCase(),
              style: const TextStyle(
                color: NesoColors.primary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _formatTitle(group.baseName),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: NesoColors.textLight,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Precio',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 11),
            ),
            Text(
              _priceRangeText(group),
              style: const TextStyle(
                color: NesoColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Cuota base (12 cuotas)',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 11),
            ),
            Text(
              _installment12Text(group),
              style: const TextStyle(
                color: NesoColors.textLight,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Versiones disponibles',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 11),
            ),
            Text(
              '$availableCount de ${group.variants.length}',
              style: const TextStyle(
                color: NesoColors.textLight,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  onSelectGroup(group);
                },
                child: const Text(
                  'Ver equipo',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      decoration: const BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Comparador Cara a Cara (VS)',
              style: TextStyle(
                color: NesoColors.textLight,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildColumn(context, firstGroup),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 110),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      color: NesoColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                _buildColumn(context, secondGroup),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: NesoColors.primary,
                  side: const BorderSide(color: NesoColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _openFullVsMode(context),
                icon: const Icon(Icons.analytics_outlined),
                label: const Text(
                  'Ver métricas y benchmarks (Modo VS)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
