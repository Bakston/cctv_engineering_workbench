enum ProjectStage {
  proposal, // Этап КП / предпроектная проработка
  commissioning, // Пусконаладка / монтаж
  operation, // Эксплуатация на объекте
  archive, // Архив / завершён
}

enum CameraLifecycleStatus {
  planned, // Заложено в КП / проекте
  installed, // Смонтировано
  active, // В работе
  offline, // Нет связи / требует внимания
  maintenance, // На обслуживании / ремонте
  spare, // Резерв / ЗИП
}

class CameraItem {
  final String id;
  final String name;
  final String location;
  final CameraLifecycleStatus status;
  final String notes;

  // Параметры для КП и расчётов
  final String vendor;
  final String modelName;
  final double megapixels;
  final double focalLengthMm;
  final double targetDistanceM;
  final double powerWatts;
  final double cableLengthM;
  final double cableCrossSectionMm2;
  final double? unitPrice;

  // Фактические сетевые и эксплуатационные данные
  final String? ipAddress;
  final String? subnetMask;
  final String? gateway;
  final String? macAddress;
  final String? serialNumber;
  final String? rtspUrl;
  final double? lastPingMs;
  final double? lastPacketLossPercent;

  // Сохранённые результаты расчётов по камере
  final double? calculatedBitrateMbps;
  final double? calculatedStorageGb;
  final double? calculatedPixelsPerMeter;
  final double? calculatedVoltageDropV;

  final DateTime updatedAt;

  const CameraItem({
    required this.id,
    required this.name,
    this.location = '',
    this.status = CameraLifecycleStatus.planned,
    this.notes = '',
    this.vendor = '',
    this.modelName = '',
    this.megapixels = 4.0,
    this.focalLengthMm = 2.8,
    this.targetDistanceM = 10.0,
    this.powerWatts = 7.5,
    this.cableLengthM = 30.0,
    this.cableCrossSectionMm2 = 0.20,
    this.unitPrice,
    this.ipAddress,
    this.subnetMask,
    this.gateway,
    this.macAddress,
    this.serialNumber,
    this.rtspUrl,
    this.lastPingMs,
    this.lastPacketLossPercent,
    this.calculatedBitrateMbps,
    this.calculatedStorageGb,
    this.calculatedPixelsPerMeter,
    this.calculatedVoltageDropV,
    required this.updatedAt,
  });

  CameraItem copyWith({
    String? id,
    String? name,
    String? location,
    CameraLifecycleStatus? status,
    String? notes,
    String? vendor,
    String? modelName,
    double? megapixels,
    double? focalLengthMm,
    double? targetDistanceM,
    double? powerWatts,
    double? cableLengthM,
    double? cableCrossSectionMm2,
    double? unitPrice,
    String? ipAddress,
    String? subnetMask,
    String? gateway,
    String? macAddress,
    String? serialNumber,
    String? rtspUrl,
    double? lastPingMs,
    double? lastPacketLossPercent,
    double? calculatedBitrateMbps,
    double? calculatedStorageGb,
    double? calculatedPixelsPerMeter,
    double? calculatedVoltageDropV,
    DateTime? updatedAt,
  }) {
    return CameraItem(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      vendor: vendor ?? this.vendor,
      modelName: modelName ?? this.modelName,
      megapixels: megapixels ?? this.megapixels,
      focalLengthMm: focalLengthMm ?? this.focalLengthMm,
      targetDistanceM: targetDistanceM ?? this.targetDistanceM,
      powerWatts: powerWatts ?? this.powerWatts,
      cableLengthM: cableLengthM ?? this.cableLengthM,
      cableCrossSectionMm2: cableCrossSectionMm2 ?? this.cableCrossSectionMm2,
      unitPrice: unitPrice ?? this.unitPrice,
      ipAddress: ipAddress ?? this.ipAddress,
      subnetMask: subnetMask ?? this.subnetMask,
      gateway: gateway ?? this.gateway,
      macAddress: macAddress ?? this.macAddress,
      serialNumber: serialNumber ?? this.serialNumber,
      rtspUrl: rtspUrl ?? this.rtspUrl,
      lastPingMs: lastPingMs ?? this.lastPingMs,
      lastPacketLossPercent:
          lastPacketLossPercent ?? this.lastPacketLossPercent,
      calculatedBitrateMbps:
          calculatedBitrateMbps ?? this.calculatedBitrateMbps,
      calculatedStorageGb: calculatedStorageGb ?? this.calculatedStorageGb,
      calculatedPixelsPerMeter:
          calculatedPixelsPerMeter ?? this.calculatedPixelsPerMeter,
      calculatedVoltageDropV:
          calculatedVoltageDropV ?? this.calculatedVoltageDropV,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'status': status.name,
      'notes': notes,
      'vendor': vendor,
      'modelName': modelName,
      'megapixels': megapixels,
      'focalLengthMm': focalLengthMm,
      'targetDistanceM': targetDistanceM,
      'powerWatts': powerWatts,
      'cableLengthM': cableLengthM,
      'cableCrossSectionMm2': cableCrossSectionMm2,
      'unitPrice': unitPrice,
      'ipAddress': ipAddress,
      'subnetMask': subnetMask,
      'gateway': gateway,
      'macAddress': macAddress,
      'serialNumber': serialNumber,
      'rtspUrl': rtspUrl,
      'lastPingMs': lastPingMs,
      'lastPacketLossPercent': lastPacketLossPercent,
      'calculatedBitrateMbps': calculatedBitrateMbps,
      'calculatedStorageGb': calculatedStorageGb,
      'calculatedPixelsPerMeter': calculatedPixelsPerMeter,
      'calculatedVoltageDropV': calculatedVoltageDropV,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CameraItem.fromJson(Map<String, dynamic> json) {
    return CameraItem(
      id: json['id'] as String,
      name: json['name'] as String,
      location: (json['location'] as String?) ?? '',
      status: CameraLifecycleStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => CameraLifecycleStatus.planned,
      ),
      notes: (json['notes'] as String?) ?? '',
      vendor: (json['vendor'] as String?) ?? '',
      modelName: (json['modelName'] as String?) ?? '',
      megapixels: ((json['megapixels'] as num?) ?? 4.0).toDouble(),
      focalLengthMm: ((json['focalLengthMm'] as num?) ?? 2.8).toDouble(),
      targetDistanceM: ((json['targetDistanceM'] as num?) ?? 10.0).toDouble(),
      powerWatts: ((json['powerWatts'] as num?) ?? 7.5).toDouble(),
      cableLengthM: ((json['cableLengthM'] as num?) ?? 30.0).toDouble(),
      cableCrossSectionMm2: ((json['cableCrossSectionMm2'] as num?) ?? 0.20)
          .toDouble(),
      unitPrice: (json['unitPrice'] as num?)?.toDouble(),
      ipAddress: json['ipAddress'] as String?,
      subnetMask: json['subnetMask'] as String?,
      gateway: json['gateway'] as String?,
      macAddress: json['macAddress'] as String?,
      serialNumber: json['serialNumber'] as String?,
      rtspUrl: json['rtspUrl'] as String?,
      lastPingMs: (json['lastPingMs'] as num?)?.toDouble(),
      lastPacketLossPercent: (json['lastPacketLossPercent'] as num?)
          ?.toDouble(),
      calculatedBitrateMbps: (json['calculatedBitrateMbps'] as num?)
          ?.toDouble(),
      calculatedStorageGb: (json['calculatedStorageGb'] as num?)?.toDouble(),
      calculatedPixelsPerMeter: (json['calculatedPixelsPerMeter'] as num?)
          ?.toDouble(),
      calculatedVoltageDropV: (json['calculatedVoltageDropV'] as num?)
          ?.toDouble(),
      updatedAt:
          DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class Project {
  final String id;
  final String title;
  final String clientName;
  final String siteAddress;
  final ProjectStage stage;
  final int archiveDays;
  final int hddNominalTb;
  final String notes;
  final List<CameraItem> cameras;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int syncVersion;
  final bool isDirty;

  const Project({
    required this.id,
    required this.title,
    this.clientName = '',
    this.siteAddress = '',
    this.stage = ProjectStage.proposal,
    this.archiveDays = 30,
    this.hddNominalTb = 4,
    this.notes = '',
    this.cameras = const [],
    required this.createdAt,
    required this.updatedAt,
    this.syncVersion = 1,
    this.isDirty = true,
  });

  double get totalCamerasPowerWatts =>
      cameras.fold(0.0, (sum, cam) => sum + cam.powerWatts);

  double? get totalEquipmentCost {
    final priced = cameras.where((c) => c.unitPrice != null).toList();
    if (priced.isEmpty) return null;
    return priced.fold<double>(0.0, (sum, cam) => sum + (cam.unitPrice ?? 0.0));
  }

  Project copyWith({
    String? id,
    String? title,
    String? clientName,
    String? siteAddress,
    ProjectStage? stage,
    int? archiveDays,
    int? hddNominalTb,
    String? notes,
    List<CameraItem>? cameras,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? syncVersion,
    bool? isDirty,
  }) {
    return Project(
      id: id ?? this.id,
      title: title ?? this.title,
      clientName: clientName ?? this.clientName,
      siteAddress: siteAddress ?? this.siteAddress,
      stage: stage ?? this.stage,
      archiveDays: archiveDays ?? this.archiveDays,
      hddNominalTb: hddNominalTb ?? this.hddNominalTb,
      notes: notes ?? this.notes,
      cameras: cameras ?? this.cameras,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      isDirty: isDirty ?? this.isDirty,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'clientName': clientName,
      'siteAddress': siteAddress,
      'stage': stage.name,
      'archiveDays': archiveDays,
      'hddNominalTb': hddNominalTb,
      'notes': notes,
      'cameras': cameras.map((c) => c.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'syncVersion': syncVersion,
      'isDirty': isDirty,
    };
  }

  factory Project.fromJson(Map<String, dynamic> json) {
    final rawCameras = (json['cameras'] as List<dynamic>?) ?? const [];
    return Project(
      id: json['id'] as String,
      title: json['title'] as String,
      clientName: (json['clientName'] as String?) ?? '',
      siteAddress: (json['siteAddress'] as String?) ?? '',
      stage: ProjectStage.values.firstWhere(
        (e) => e.name == json['stage'],
        orElse: () => ProjectStage.proposal,
      ),
      archiveDays: (json['archiveDays'] as int?) ?? 30,
      hddNominalTb: (json['hddNominalTb'] as int?) ?? 4,
      notes: (json['notes'] as String?) ?? '',
      cameras: rawCameras
          .map(
            (item) =>
                CameraItem.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
      syncVersion: (json['syncVersion'] as int?) ?? 1,
      isDirty: (json['isDirty'] as bool?) ?? true,
    );
  }
}
