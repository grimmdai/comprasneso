import 'dart:convert';
import 'package:http/http.dart' as http;

class BcvRateModel {
  final String fuente;
  final String nombre;
  final double? compra;
  final double? venta;
  final double promedio;
  final String fechaActualizacion;

  BcvRateModel({
    required this.fuente,
    required this.nombre,
    this.compra,
    this.venta,
    required this.promedio,
    required this.fechaActualizacion,
  });

  factory BcvRateModel.fromJson(Map<String, dynamic> json) {
    return BcvRateModel(
      fuente: json['fuente'] ?? '',
      nombre: json['nombre'] ?? '',
      compra: json['compra'] != null ? (json['compra'] as num).toDouble() : null,
      venta: json['venta'] != null ? (json['venta'] as num).toDouble() : null,
      promedio: (json['promedio'] ?? 0.0).toDouble(),
      fechaActualizacion: json['fechaActualizacion'] ?? '',
    );
  }
}

class BcvRateService {
  // Endpoint oficial de DolarAPI para Venezuela
  static const String _bcvApiUrl = 'https://ve.dolarapi.com/v1/dolares/oficial';

  /// Obtiene la tasa oficial mapeando el esquema JSON completo
  static Future<double> fetchBcvRate() async {
    try {
      final response = await http.get(Uri.parse(_bcvApiUrl));
      if (response.statusCode == 200) {
        final Map<String, dynamic> decodedJson = json.decode(response.body);
        
        // Mapeo utilizando el modelo basado en el schema JSON oficial
        final BcvRateModel bcvData = BcvRateModel.fromJson(decodedJson);
        
        print('✅ Tasa BCV oficial obtenida (${bcvData.fuente}): ${bcvData.promedio} (Actualizado: ${bcvData.fechaActualizacion})');
        
        return bcvData.promedio > 0 ? bcvData.promedio : 36.5;
      }
    } catch (e) {
      print('❌ Error al procesar el JSON del BCV: $e');
    }
    return 36.5; // Fallback de seguridad en caso de fallo de red
  }
}
