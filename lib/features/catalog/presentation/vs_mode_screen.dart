import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/device_spec_model.dart';
import 'package:comprasneso/core/services/device_specs_service.dart';
import 'package:comprasneso/features/catalog/presentation/widgets/vs_comparison_bar_card.dart';
import 'package:comprasneso/features/catalog/presentation/widgets/vs_device_score_header.dart';
import 'package:comprasneso/features/catalog/presentation/widgets/vs_duel_selector_card.dart';
import 'package:comprasneso/features/catalog/presentation/widgets/vs_highlights_banner.dart';
import 'package:comprasneso/features/catalog/presentation/widgets/vs_spec_detail_card.dart';

class VsModeScreen extends StatefulWidget {
  final List<DeviceSpecModel> catalogSpecs;
  final String? initialLeftModel;
  final String? initialRightModel;

  const VsModeScreen({
    super.key,
    required this.catalogSpecs,
    this.initialLeftModel,
    this.initialRightModel,
  });

  @override
  State<VsModeScreen> createState() => _VsModeScreenState();
}

class _VsModeScreenState extends State<VsModeScreen> {
  final DeviceSpecsService _specsService = DeviceSpecsService();
  late List<DeviceSpecModel> _allSpecs;
  DeviceSpecModel? _leftDevice;
  DeviceSpecModel? _rightDevice;

  @override
  void initState() {
    super.initState();
    _allSpecs = List<DeviceSpecModel>.from(widget.catalogSpecs);
    if (_allSpecs.isNotEmpty) {
      _leftDevice = _findSpec(widget.initialLeftModel) ?? _allSpecs.first;
      _rightDevice = _findSpec(widget.initialRightModel) ??
          (_allSpecs.length > 1 ? _allSpecs[1] : _allSpecs.first);
    }
    _syncLatestSpecs();
  }

  Future<void> _syncLatestSpecs() async {
    final remoteSpecs = await _specsService.fetchAllSpecs();
    if (!mounted || remoteSpecs.isEmpty) return;

    final merged = <DeviceSpecModel>[...remoteSpecs];
    for (final existing in _allSpecs) {
      if (!merged.any((r) => r.id == existing.id)) {
        merged.add(existing);
      }
    }

    setState(() {
      _allSpecs = merged;
      if (_leftDevice != null) {
        _leftDevice = _findSpec(_leftDevice!.model) ?? _leftDevice;
      }
      if (_rightDevice != null) {
        _rightDevice = _findSpec(_rightDevice!.model) ?? _rightDevice;
      }
    });
  }

  DeviceSpecModel? _findSpec(String? modelName) {
    if (modelName == null || modelName.trim().isEmpty) return null;
    final cleanName = modelName.trim().toLowerCase();
    final targetId = _specsService.normalizeModelId(modelName);
    final strippedId = _specsService.normalizeModelId(
      _specsService.stripCatalogConfigSuffix(modelName),
    );

    for (final spec in _allSpecs) {
      if (spec.model.trim().toLowerCase() == cleanName) {
        return spec;
      }
    }

    for (final spec in _allSpecs) {
      final specId = _specsService.normalizeModelId(spec.model);
      if (spec.id == targetId ||
          specId == targetId ||
          (strippedId.isNotEmpty &&
              (spec.id == strippedId || specId == strippedId))) {
        return spec;
      }
    }

    return null;
  }

  Future<void> _selectModel(bool isLeft, DeviceSpecModel selected) async {
    final fresh =
        await _specsService.getSpecByModel(selected.model) ?? selected;
    if (!mounted) return;
    setState(() {
      if (isLeft) {
        _leftDevice = fresh;
      } else {
        _rightDevice = fresh;
      }
    });
  }

  String _fmtInt(int n) {
    final s = n.abs().toString();
    final b = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return n < 0 ? '-$b' : b.toString();
  }

  String _fmtNum(double v, {int decimals = 1}) {
    if ((v - v.roundToDouble()).abs() < 0.0001) {
      return _fmtInt(v.round());
    }
    return v.toStringAsFixed(decimals);
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: NesoColors.textMuted,
        ),
      ),
    );
  }

  List<Widget> _buildMetricsForCategory(
    String category,
    DeviceSpecModel left,
    DeviceSpecModel right,
  ) {
    final generalBar = VsComparisonBarCard(
      label: 'General',
      leftValue: left.scores.general,
      rightValue: right.scores.general,
      maxValue: 100,
      leftText: left.scores.general.toStringAsFixed(1),
      rightText: right.scores.general.toStringAsFixed(1),
    );

    final perfBar = VsComparisonBarCard(
      label: 'Rendimiento',
      leftValue: left.scores.performance.toDouble(),
      rightValue: right.scores.performance.toDouble(),
      maxValue: 100,
      leftText: '${left.scores.performance}/100',
      rightText: '${right.scores.performance}/100',
    );

    if (category == 'laptop') {
      final geekL = left.geekbench6 > 0 ? left.geekbench6 : left.geekbenchMulti;
      final geekR =
          right.geekbench6 > 0 ? right.geekbench6 : right.geekbenchMulti;
      return [
        generalBar,
        VsComparisonBarCard(
          label: 'Cinebench R23',
          leftValue: left.cinebenchR23.toDouble(),
          rightValue: right.cinebenchR23.toDouble(),
          maxValue: [left.cinebenchR23, right.cinebenchR23, 1]
              .reduce((a, b) => a > b ? a : b)
              .toDouble(),
          leftText: _fmtInt(left.cinebenchR23),
          rightText: _fmtInt(right.cinebenchR23),
        ),
        VsComparisonBarCard(
          label: 'Geekbench 6',
          leftValue: geekL.toDouble(),
          rightValue: geekR.toDouble(),
          maxValue: [geekL, geekR, 1]
              .reduce((a, b) => a > b ? a : b)
              .toDouble(),
          leftText: _fmtInt(geekL),
          rightText: _fmtInt(geekR),
        ),
        perfBar,
        VsComparisonBarCard(
          label: 'Pantalla',
          leftValue: left.scores.display.toDouble(),
          rightValue: right.scores.display.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.display}/100',
          rightText: '${right.scores.display}/100',
        ),
        VsComparisonBarCard(
          label: 'Portabilidad / Bat.',
          leftValue: left.scores.battery.toDouble(),
          rightValue: right.scores.battery.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.battery}/100',
          rightText: '${right.scores.battery}/100',
        ),
        VsComparisonBarCard(
          label: 'Gráficos / Puertos',
          leftValue: left.scores.graphics.toDouble(),
          rightValue: right.scores.graphics.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.graphics}/100',
          rightText: '${right.scores.graphics}/100',
        ),
      ];
    }

    if (category == 'pc') {
      final geekL = left.geekbench6 > 0 ? left.geekbench6 : left.geekbenchMulti;
      final geekR =
          right.geekbench6 > 0 ? right.geekbench6 : right.geekbenchMulti;
      return [
        generalBar,
        VsComparisonBarCard(
          label: 'Cinebench R23',
          leftValue: left.cinebenchR23.toDouble(),
          rightValue: right.cinebenchR23.toDouble(),
          maxValue: [left.cinebenchR23, right.cinebenchR23, 1]
              .reduce((a, b) => a > b ? a : b)
              .toDouble(),
          leftText: _fmtInt(left.cinebenchR23),
          rightText: _fmtInt(right.cinebenchR23),
        ),
        VsComparisonBarCard(
          label: 'Geekbench 6',
          leftValue: geekL.toDouble(),
          rightValue: geekR.toDouble(),
          maxValue: [geekL, geekR, 1]
              .reduce((a, b) => a > b ? a : b)
              .toDouble(),
          leftText: _fmtInt(geekL),
          rightText: _fmtInt(geekR),
        ),
        perfBar,
        VsComparisonBarCard(
          label: 'Gráficos / Gaming',
          leftValue: left.scores.graphics.toDouble(),
          rightValue: right.scores.graphics.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.graphics}/100',
          rightText: '${right.scores.graphics}/100',
        ),
        VsComparisonBarCard(
          label: 'Expansión / Puertos',
          leftValue: left.scores.connectivity.toDouble(),
          rightValue: right.scores.connectivity.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.connectivity}/100',
          rightText: '${right.scores.connectivity}/100',
        ),
        VsComparisonBarCard(
          label: 'Eficiencia Térmica',
          leftValue: left.scores.thermals.toDouble(),
          rightValue: right.scores.thermals.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.thermals}/100',
          rightText: '${right.scores.thermals}/100',
        ),
      ];
    }

    if (category == 'console') {
      return [
        generalBar,
        VsComparisonBarCard(
          label: 'TFLOPS GPU',
          leftValue: left.tflopsGpu,
          rightValue: right.tflopsGpu,
          maxValue: [left.tflopsGpu, right.tflopsGpu, 1.0]
              .reduce((a, b) => a > b ? a : b),
          leftText: '${_fmtNum(left.tflopsGpu)} TFLOPS',
          rightText: '${_fmtNum(right.tflopsGpu)} TFLOPS',
        ),
        VsComparisonBarCard(
          label: 'Ancho Banda (GB/s)',
          leftValue: left.bandwidthGb,
          rightValue: right.bandwidthGb,
          maxValue: [left.bandwidthGb, right.bandwidthGb, 1.0]
              .reduce((a, b) => a > b ? a : b),
          leftText: '${_fmtNum(left.bandwidthGb)} GB/s',
          rightText: '${_fmtNum(right.bandwidthGb)} GB/s',
        ),
        perfBar,
        VsComparisonBarCard(
          label: 'Pantalla / Salida',
          leftValue: left.scores.display.toDouble(),
          rightValue: right.scores.display.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.display}/100',
          rightText: '${right.scores.display}/100',
        ),
        VsComparisonBarCard(
          label: 'Portabilidad / Bat.',
          leftValue: left.scores.battery.toDouble(),
          rightValue: right.scores.battery.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.battery}/100',
          rightText: '${right.scores.battery}/100',
        ),
        VsComparisonBarCard(
          label: 'Ecosistema / Control',
          leftValue: left.scores.ecosystem.toDouble(),
          rightValue: right.scores.ecosystem.toDouble(),
          maxValue: 100,
          leftText: '${left.scores.ecosystem}/100',
          rightText: '${right.scores.ecosystem}/100',
        ),
      ];
    }

    return [
      generalBar,
      VsComparisonBarCard(
        label: 'AnTuTu',
        leftValue: left.antutuScore.toDouble(),
        rightValue: right.antutuScore.toDouble(),
        maxValue: [left.antutuScore, right.antutuScore, 1]
            .reduce((a, b) => a > b ? a : b)
            .toDouble(),
        leftText: _fmtInt(left.antutuScore),
        rightText: _fmtInt(right.antutuScore),
      ),
      VsComparisonBarCard(
        label: 'Geekbench',
        leftValue: left.geekbenchMulti.toDouble(),
        rightValue: right.geekbenchMulti.toDouble(),
        maxValue: [left.geekbenchMulti, right.geekbenchMulti, 1]
            .reduce((a, b) => a > b ? a : b)
            .toDouble(),
        leftText: _fmtInt(left.geekbenchMulti),
        rightText: _fmtInt(right.geekbenchMulti),
      ),
      perfBar,
      VsComparisonBarCard(
        label: 'Pantalla',
        leftValue: left.scores.display.toDouble(),
        rightValue: right.scores.display.toDouble(),
        maxValue: 100,
        leftText: '${left.scores.display}/100',
        rightText: '${right.scores.display}/100',
      ),
      VsComparisonBarCard(
        label: 'Cámara',
        leftValue: left.scores.camera.toDouble(),
        rightValue: right.scores.camera.toDouble(),
        maxValue: 100,
        leftText: '${left.scores.camera}/100',
        rightText: '${right.scores.camera}/100',
      ),
      VsComparisonBarCard(
        label: 'Batería',
        leftValue: left.scores.battery.toDouble(),
        rightValue: right.scores.battery.toDouble(),
        maxValue: 100,
        leftText: '${left.scores.battery}/100',
        rightText: '${right.scores.battery}/100',
      ),
    ];
  }

  List<Widget> _buildDetailsForCategory(
    String category,
    DeviceSpecModel left,
    DeviceSpecModel right,
  ) {
    if (category == 'laptop') {
      return [
        VsSpecDetailCard(
          icon: Icons.memory,
          title: 'Procesador y GPU',
          leftValue:
              '${left.processor}${left.gpu.isNotEmpty ? ' · ${left.gpu}' : ''}',
          rightValue:
              '${right.processor}${right.gpu.isNotEmpty ? ' · ${right.gpu}' : ''}',
        ),
        VsSpecDetailCard(
          icon: Icons.developer_board,
          title: 'Memoria RAM',
          leftValue: left.ram,
          rightValue: right.ram,
        ),
        VsSpecDetailCard(
          icon: Icons.laptop_mac,
          title: 'Pantalla',
          leftValue: left.display,
          rightValue: right.display,
        ),
        VsSpecDetailCard(
          icon: Icons.usb,
          title: 'Puertos y Audio',
          leftValue: left.portsAudio.isNotEmpty ? left.portsAudio : left.speakers,
          rightValue:
              right.portsAudio.isNotEmpty ? right.portsAudio : right.speakers,
        ),
        VsSpecDetailCard(
          icon: Icons.battery_charging_full,
          title: 'Batería y Carga',
          leftValue: left.battery,
          rightValue: right.battery,
        ),
      ];
    }

    if (category == 'pc') {
      return [
        VsSpecDetailCard(
          icon: Icons.memory,
          title: 'Procesador y GPU',
          leftValue:
              '${left.processor}${left.gpu.isNotEmpty ? ' · ${left.gpu}' : ''}',
          rightValue:
              '${right.processor}${right.gpu.isNotEmpty ? ' · ${right.gpu}' : ''}',
        ),
        VsSpecDetailCard(
          icon: Icons.developer_board,
          title: 'Memoria RAM',
          leftValue: left.ram,
          rightValue: right.ram,
        ),
        VsSpecDetailCard(
          icon: Icons.desktop_windows,
          title: 'Almacenamiento y Pantalla',
          leftValue: left.storageDisplay.isNotEmpty
              ? left.storageDisplay
              : left.display,
          rightValue: right.storageDisplay.isNotEmpty
              ? right.storageDisplay
              : right.display,
        ),
        VsSpecDetailCard(
          icon: Icons.settings_input_hdmi,
          title: 'Conectividad y Puertos',
          leftValue: left.connectivityPorts,
          rightValue: right.connectivityPorts,
        ),
        VsSpecDetailCard(
          icon: Icons.ac_unit,
          title: 'Formato y Refrigeración',
          leftValue: left.formCooling,
          rightValue: right.formCooling,
        ),
      ];
    }

    if (category == 'console') {
      return [
        VsSpecDetailCard(
          icon: Icons.memory,
          title: 'Procesador y GPU',
          leftValue:
              '${left.processor}${left.gpu.isNotEmpty ? ' · ${left.gpu}' : ''}',
          rightValue:
              '${right.processor}${right.gpu.isNotEmpty ? ' · ${right.gpu}' : ''}',
        ),
        VsSpecDetailCard(
          icon: Icons.storage,
          title: 'RAM y Almacenamiento',
          leftValue: left.ramStorage.isNotEmpty ? left.ramStorage : left.ram,
          rightValue:
              right.ramStorage.isNotEmpty ? right.ramStorage : right.ram,
        ),
        VsSpecDetailCard(
          icon: Icons.tv,
          title: 'Pantalla / Salida de Video',
          leftValue: left.displayOutput.isNotEmpty
              ? left.displayOutput
              : left.display,
          rightValue: right.displayOutput.isNotEmpty
              ? right.displayOutput
              : right.display,
        ),
        VsSpecDetailCard(
          icon: Icons.sports_esports,
          title: 'Controles y Audio',
          leftValue: left.controlsAudio.isNotEmpty
              ? left.controlsAudio
              : left.speakers,
          rightValue: right.controlsAudio.isNotEmpty
              ? right.controlsAudio
              : right.speakers,
        ),
        VsSpecDetailCard(
          icon: Icons.battery_charging_full,
          title: 'Batería y Formato',
          leftValue:
              left.batteryForm.isNotEmpty ? left.batteryForm : left.battery,
          rightValue:
              right.batteryForm.isNotEmpty ? right.batteryForm : right.battery,
        ),
      ];
    }

    return [
      VsSpecDetailCard(
        icon: Icons.memory,
        title: 'Chipset y Memoria',
        leftValue: '${left.processor} · ${left.ram}',
        rightValue: '${right.processor} · ${right.ram}',
      ),
      VsSpecDetailCard(
        icon: Icons.smartphone,
        title: 'Pantalla',
        leftValue: left.display,
        rightValue: right.display,
      ),
      VsSpecDetailCard(
        icon: Icons.camera_alt_outlined,
        title: 'Cámara',
        leftValue: left.camera,
        rightValue: right.camera,
      ),
      VsSpecDetailCard(
        icon: Icons.battery_charging_full,
        title: 'Batería y Carga',
        leftValue: left.battery,
        rightValue: right.battery,
      ),
      VsSpecDetailCard(
        icon: Icons.volume_up_outlined,
        title: 'Audio',
        leftValue: left.speakers,
        rightValue: right.speakers,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final left = _leftDevice;
    final right = _rightDevice;

    return Scaffold(
      backgroundColor: NesoColors.background,
      body: SafeArea(
        child: (left == null || right == null)
            ? const Center(
                child: Text(
                  'No hay modelos disponibles para comparar.',
                  style: TextStyle(color: NesoColors.textLight),
                ),
              )
            : Stack(
                children: [
                  ListView(
                    padding: const EdgeInsets.fromLTRB(14, 62, 14, 14),
                    children: [
                      VsDeviceScoreHeader(left: left, right: right),
                      const SizedBox(height: 12),
                      VsDuelSelectorCard(
                        options: _allSpecs,
                        leftDevice: left,
                        rightDevice: right,
                        onLeftChanged: (v) => _selectModel(true, v),
                        onRightChanged: (v) => _selectModel(false, v),
                      ),
                      const SizedBox(height: 12),
                      VsHighlightsBanner(left: left, right: right),
                      _sectionTitle('MÉTRICAS Y BENCHMARKS'),
                      ..._buildMetricsForCategory(
                        left.effectiveCategory,
                        left,
                        right,
                      ),
                      _sectionTitle('FICHA TÉCNICA DETALLADA'),
                      ..._buildDetailsForCategory(
                        left.effectiveCategory,
                        left,
                        right,
                      ),
                    ],
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Material(
                      color: NesoColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Colors.white12),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.maybePop(context),
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
                            color: NesoColors.textLight,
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