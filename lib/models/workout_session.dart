class WorkoutSession {
  final String id;
  final DateTime startTime;
  DateTime? endTime;
  final Map<int, Duration> timeInZones;
  final List<DateTime> peakFatiguePeriods;
  bool isActive;
  bool isFatigueTrackingActive;

  WorkoutSession({
    required this.id,
    required this.startTime,
    this.endTime,
    Map<int, Duration>? timeInZones,
    List<DateTime>? peakFatiguePeriods,
    this.isActive = true,
    this.isFatigueTrackingActive = false,
  })  : timeInZones = timeInZones ?? {
          1: Duration.zero,
          2: Duration.zero,
          3: Duration.zero,
          4: Duration.zero,
          5: Duration.zero,
        },
        peakFatiguePeriods = peakFatiguePeriods ?? [];

  Duration get duration {
    final end = endTime ?? DateTime.now();
    return end.difference(startTime);
  }

  void addTimeInZone(int zone, Duration duration) {
    timeInZones[zone] = (timeInZones[zone] ?? Duration.zero) + duration;
  }

  void addPeakFatiguePeriod(DateTime timestamp) {
    if (!peakFatiguePeriods.contains(timestamp)) {
      peakFatiguePeriods.add(timestamp);
    }
  }

  void stop() {
    endTime = DateTime.now();
    isActive = false;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'duration': duration.inSeconds,
      'timeInZones': timeInZones.map((k, v) => MapEntry(k.toString(), v.inSeconds)),
      'peakFatiguePeriods': peakFatiguePeriods.map((e) => e.toIso8601String()).toList(),
    };
  }
}

