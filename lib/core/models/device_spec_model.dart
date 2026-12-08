class DeviceScores {
  final int performance;
  final int display;
  final int camera;
  final int battery;
  final int graphics;
  final int connectivity;
  final int thermals;
  final int ecosystem;
  final double general;

  const DeviceScores({
    required this.performance,
    required this.display,
    required this.camera,
    required this.battery,
    this.graphics = 0,
    this.connectivity = 0,
    this.thermals = 0,
    this.ecosystem = 0,
    required this.general,
  });

  factory DeviceScores.fromMap(Map<String, dynamic> map) {
    int toInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.round();
      return int.tryParse(v?.toString() ?? '') ?? 0;
    }

    double toDouble(dynamic v) {
      if (v is double) return v;
      if (v is num) return v.toDouble();
      return double.tryParse((v?.toString() ?? '').replaceAll(',', '.')) ?? 0.0;
    }

    return DeviceScores(
      performance: toInt(map['performance']),
      display: toInt(map['display']),
      camera: toInt(map['camera']),
      battery: toInt(map['battery']),
      graphics: toInt(map['graphics']),
      connectivity: toInt(map['connectivity']),
      thermals: toInt(map['thermals']),
      ecosystem: toInt(map['ecosystem']),
      general: toDouble(map['general']),
    );
  }
}

class DeviceSpecModel {
  final String id;
  final String model;
  final String category;
  final String imageUrl;
  final String processor;
  final String gpu;
  final String ram;
  final String display;
  final String camera;
  final String speakers;
  final String battery;
  final String portsAudio;
  final String storageDisplay;
  final String connectivityPorts;
  final String formCooling;
  final String ramStorage;
  final String displayOutput;
  final String controlsAudio;
  final String batteryForm;
  final int antutuScore;
  final int geekbenchMulti;
  final int geekbench6;
  final int cinebenchR23;
  final double tflopsGpu;
  final double bandwidthGb;
  final DeviceScores scores;

  const DeviceSpecModel({
    required this.id,
    required this.model,
    this.category = 'phone',
    this.imageUrl = '',
    required this.processor,
    this.gpu = '',
    required this.ram,
    required this.display,
    required this.camera,
    required this.speakers,
    required this.battery,
    this.portsAudio = '',
    this.storageDisplay = '',
    this.connectivityPorts = '',
    this.formCooling = '',
    this.ramStorage = '',
    this.displayOutput = '',
    this.controlsAudio = '',
    this.batteryForm = '',
    required this.antutuScore,
    required this.geekbenchMulti,
    this.geekbench6 = 0,
    this.cinebenchR23 = 0,
    this.tflopsGpu = 0,
    this.bandwidthGb = 0,
    required this.scores,
  });

  String get effectiveCategory {
    final c = category.trim().toLowerCase();
    if (c == 'laptop' || c == 'pc' || c == 'console' || c == 'phone') {
      return c;
    }
    return 'phone';
  }

  factory DeviceSpecModel.fromFirestore(String docId, Map<String, dynamic> data) {
    int toInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.round();
      final cleaned =
          (v?.toString() ?? '').replaceAll('.', '').replaceAll(',', '').trim();
      return int.tryParse(cleaned) ?? 0;
    }

    double toDouble(dynamic v) {
      if (v is double) return v;
      if (v is num) return v.toDouble();
      final cleaned = (v?.toString() ?? '').replaceAll(',', '.').trim();
      return double.tryParse(cleaned) ?? 0.0;
    }

    final scoresMap =
        (data['scores'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

    final rawCat = (data['category'] ?? 'phone').toString().trim().toLowerCase();
    final geekMulti = toInt(data['geekbenchMulti']);
    final geek6 = toInt(data['geekbench6']);

    return DeviceSpecModel(
      id: docId,
      model: (data['model'] ?? docId).toString(),
      category: rawCat.isEmpty ? 'phone' : rawCat,
      imageUrl: (data['imageUrl'] ?? '').toString().trim(),
      processor: (data['processor'] ?? '').toString(),
      gpu: (data['gpu'] ?? '').toString(),
      ram: (data['ram'] ?? '').toString(),
      display: (data['display'] ?? '').toString(),
      camera: (data['camera'] ?? '').toString(),
      speakers: (data['speakers'] ?? '').toString(),
      battery: (data['battery'] ?? '').toString(),
      portsAudio: (data['portsAudio'] ?? '').toString(),
      storageDisplay: (data['storageDisplay'] ?? '').toString(),
      connectivityPorts: (data['connectivityPorts'] ?? '').toString(),
      formCooling: (data['formCooling'] ?? '').toString(),
      ramStorage: (data['ramStorage'] ?? '').toString(),
      displayOutput: (data['displayOutput'] ?? '').toString(),
      controlsAudio: (data['controlsAudio'] ?? '').toString(),
      batteryForm: (data['batteryForm'] ?? '').toString(),
      antutuScore: toInt(data['antutuScore']),
      geekbenchMulti: geekMulti > 0 ? geekMulti : geek6,
      geekbench6: geek6 > 0 ? geek6 : geekMulti,
      cinebenchR23: toInt(data['cinebenchR23']),
      tflopsGpu: toDouble(data['tflopsGpu']),
      bandwidthGb: toDouble(data['bandwidthGb']),
      scores: DeviceScores.fromMap(scoresMap),
    );
  }
}
