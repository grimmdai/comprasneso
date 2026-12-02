import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/device_spec_model.dart';

class VsDuelSelectorCard extends StatelessWidget {
  final List<DeviceSpecModel> options;
  final DeviceSpecModel leftDevice;
  final DeviceSpecModel rightDevice;
  final ValueChanged<DeviceSpecModel> onLeftChanged;
  final ValueChanged<DeviceSpecModel> onRightChanged;

  const VsDuelSelectorCard({
    super.key,
    required this.options,
    required this.leftDevice,
    required this.rightDevice,
    required this.onLeftChanged,
    required this.onRightChanged,
  });

  Widget _dropdown({
    required String label,
    required Color labelColor,
    required Alignment alignment,
    required DeviceSpecModel current,
    required ValueChanged<DeviceSpecModel> onChanged,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: alignment == Alignment.centerRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<DeviceSpecModel>(
            isExpanded: true,
            value: options.contains(current) ? current : null,
            dropdownColor: NesoColors.surface,
            style: const TextStyle(
              color: NesoColors.textLight,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              filled: true,
              fillColor: NesoColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            items: options
                .map(
                  (d) => DropdownMenuItem(
                    value: d,
                    child: Text(d.model, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) onChanged(val);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          _dropdown(
            label: 'EQUIPO A',
            labelColor: NesoColors.primary,
            alignment: Alignment.centerLeft,
            current: leftDevice,
            onChanged: onLeftChanged,
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(8, 18, 8, 0),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: NesoColors.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'VS',
              style: TextStyle(
                color: NesoColors.primary,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          _dropdown(
            label: 'EQUIPO B',
            labelColor: const Color(0xFF2DD4BF),
            alignment: Alignment.centerRight,
            current: rightDevice,
            onChanged: onRightChanged,
          ),
        ],
      ),
    );
  }
}
