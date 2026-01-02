import 'package:flutter/material.dart';
import '../models/workout_session.dart';
import '../services/storage_service.dart';
import '../utils/zone_calculator.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final StorageService _storageService = StorageService();
  final ZoneCalculator _zoneCalculator = ZoneCalculator();
  List<String> _workoutIds = [];
  String? _selectedWorkoutId;
  WorkoutSession? _selectedWorkout;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWorkouts();
  }

  Future<void> _loadWorkouts() async {
    setState(() {
      _isLoading = true;
    });

    final ids = await _storageService.getAllWorkoutIds();
    setState(() {
      _workoutIds = ids;
      _isLoading = false;
      if (ids.isNotEmpty) {
        _selectedWorkoutId = ids.first;
        _loadWorkoutData(ids.first);
      }
    });
  }

  Future<void> _loadWorkoutData(String workoutId) async {
    final data = await _storageService.loadWorkoutData(workoutId);
    
    // Calculate time in zones from data
    final timeInZones = <int, Duration>{
      1: Duration.zero,
      2: Duration.zero,
      3: Duration.zero,
      4: Duration.zero,
      5: Duration.zero,
    };

    DateTime? startTime;
    DateTime? endTime;
    final peakFatiguePeriods = <DateTime>[];

    for (var i = 0; i < data.length; i++) {
      final current = data[i];
      if (startTime == null) {
        startTime = current.timestamp;
      }
      endTime = current.timestamp;

      // Calculate time in zone (approximate - 1 second per data point)
      if (i > 0) {
        final prev = data[i - 1];
        final timeDiff = current.timestamp.difference(prev.timestamp);
        timeInZones[prev.zone] = (timeInZones[prev.zone] ?? Duration.zero) + timeDiff;
      }

      // Track peak fatigue periods
      if (current.fatigueProbability > 0.7) {
        peakFatiguePeriods.add(current.timestamp);
      }
    }

    setState(() {
      _selectedWorkout = WorkoutSession(
        id: workoutId,
        startTime: startTime ?? DateTime.now(),
        endTime: endTime,
        timeInZones: timeInZones,
        peakFatiguePeriods: peakFatiguePeriods,
        isActive: false,
      );
    });
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Summary'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _workoutIds.isEmpty
              ? const Center(child: Text('No workouts found'))
              : Column(
                  children: [
                    // Workout selector
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DropdownButton<String>(
                        value: _selectedWorkoutId,
                        isExpanded: true,
                        items: _workoutIds.map((id) {
                          return DropdownMenuItem(
                            value: id,
                            child: Text('Workout: $id'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedWorkoutId = value;
                            });
                            _loadWorkoutData(value);
                          }
                        },
                      ),
                    ),

                    // Summary content
                    if (_selectedWorkout != null)
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Workout duration
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Workout Duration',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _formatDuration(_selectedWorkout!.duration),
                                        style: const TextStyle(fontSize: 24),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Time in zones
                              const Text(
                                'Time in Zones',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...List.generate(5, (index) {
                                final zone = index + 1;
                                final duration = _selectedWorkout!.timeInZones[zone] ?? Duration.zero;
                                final totalDuration = _selectedWorkout!.duration.inSeconds;
                                final percentage = totalDuration > 0
                                    ? (duration.inSeconds / totalDuration * 100)
                                    : 0.0;

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Zone $zone - ${_zoneCalculator.getZoneName(zone)}',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            Text(
                                              '${percentage.toStringAsFixed(1)}%',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(_formatDuration(duration)),
                                        const SizedBox(height: 8),
                                        LinearProgressIndicator(
                                          value: percentage / 100,
                                          backgroundColor: Colors.grey[300],
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            _getZoneColor(zone),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 16),

                              // Peak fatigue periods
                              const Text(
                                'Peak Fatigue Periods',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (_selectedWorkout!.peakFatiguePeriods.isEmpty)
                                const Card(
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Text('No peak fatigue periods detected'),
                                  ),
                                )
                              else
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: _selectedWorkout!.peakFatiguePeriods.map((period) {
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 8),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.warning, color: Colors.red),
                                              const SizedBox(width: 8),
                                              Text(
                                                period.toString().substring(0, 19),
                                                style: const TextStyle(fontSize: 14),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }

  Color _getZoneColor(int zone) {
    switch (zone) {
      case 1:
        return Colors.blue;
      case 2:
        return Colors.green;
      case 3:
        return Colors.yellow;
      case 4:
        return Colors.orange;
      case 5:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

