class ModelVersion {
  final String version;
  final DateTime lastTrained;
  final String? downloadUrl;

  ModelVersion({
    required this.version,
    required this.lastTrained,
    this.downloadUrl,
  });

  factory ModelVersion.fromJson(Map<String, dynamic> json) {
    return ModelVersion(
      version: json['version'] as String,
      lastTrained: DateTime.parse(json['lastTrained'] as String),
      downloadUrl: json['downloadUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'lastTrained': lastTrained.toIso8601String(),
      'downloadUrl': downloadUrl,
    };
  }
}

enum TrainingStatus {
  queued,
  running,
  succeeded,
  failed,
}

extension TrainingStatusExtension on TrainingStatus {
  String get displayName {
    switch (this) {
      case TrainingStatus.queued:
        return 'Queued';
      case TrainingStatus.running:
        return 'Running';
      case TrainingStatus.succeeded:
        return 'Succeeded';
      case TrainingStatus.failed:
        return 'Failed';
    }
  }
}

