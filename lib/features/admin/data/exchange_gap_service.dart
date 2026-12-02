import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';

class ExchangeGapSnapshot {
  final double bcvRate;
  final double parallelRate;
  final double gapVES;
  final double gapPercent;
  final String updatedAt;

  const ExchangeGapSnapshot({
    required this.bcvRate,
    required this.parallelRate,
    required this.gapVES,
    required this.gapPercent,
    required this.updatedAt,
  });
}

class ExchangeGapService {
  static const String _parallelApiUrl =
      'https://ve.dolarapi.com/v1/dolares/paralelo';

  static Future<ExchangeGapSnapshot> fetchGapSnapshot() async {
    final bcvRate = await BcvRateService.fetchBcvRate();
    double parallelRate = bcvRate;
    String updatedAt = '';

    try {
      final response = await http.get(Uri.parse(_parallelApiUrl));
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body) as Map<String, dynamic>;
        final model = BcvRateModel.fromJson(decoded);
        if (model.promedio > 0) {
          parallelRate = model.promedio;
        }
        updatedAt = model.fechaActualizacion;
      }
    } catch (_) {
      parallelRate = bcvRate;
    }

    final gapVES = parallelRate - bcvRate;
    final gapPercent =
        bcvRate > 0 ? ((parallelRate - bcvRate) / bcvRate) * 100 : 0.0;

    return ExchangeGapSnapshot(
      bcvRate: bcvRate,
      parallelRate: parallelRate,
      gapVES: gapVES,
      gapPercent: gapPercent,
      updatedAt: updatedAt,
    );
  }
}
