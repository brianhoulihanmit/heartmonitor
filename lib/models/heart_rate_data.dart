class HeartRateData {
  final DateTime timestamp;
  final int heartRate;
  final int zone;
  final double fatigueProbability;
  final String workoutId;

  HeartRateData({
    required this.timestamp,
    required this.heartRate,
    required this.zone,
    required this.fatigueProbability,
    required this.workoutId,
  });

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'heartRate': heartRate,
      'zone': zone,
      'fatigueProbability': fatigueProbability,
      'workoutId': workoutId,
    };
  }

  String toCsvRow() {
    return '${timestamp.toIso8601String()},$heartRate,$zone,$fatigueProbability,$workoutId';
  }

  factory HeartRateData.fromCsvRow(String row, String workoutId) {
    final parts = row.split(',');
    return HeartRateData(
      timestamp: DateTime.parse(parts[0]),
      heartRate: int.parse(parts[1]),
      zone: int.parse(parts[2]),
      fatigueProbability: double.parse(parts[3]),
      workoutId: workoutId,
    );
  }
}

