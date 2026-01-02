import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/heart_rate_data.dart';
import '../models/workout_session.dart';
import '../models/model_version.dart';
import '../services/ble_service.dart';
import '../services/ml_service.dart';
import '../services/storage_service.dart';
import '../services/azure_service.dart';
import '../utils/zone_calculator.dart';
import '../utils/constants.dart';
import '../widgets/zone_indicator.dart';
import '../widgets/fatigue_warning.dart';
import '../widgets/control_buttons.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final BleService _bleService = BleService();
  final MlService _mlService = MlService();
  final StorageService _storageService = StorageService();
  final AzureService _azureService = AzureService();
  final ZoneCalculator _zoneCalculator = ZoneCalculator();

  int? _currentHeartRate;
  int _currentZone = 1;
  double _fatigueProbability = 0.0;
  bool _isWorkoutActive = false;
  bool _isFatigueTrackingActive = false;
  WorkoutSession? _currentWorkout;
  StreamSubscription<int>? _heartRateSubscription;
  Timer? _zoneTimeTracker;
  DateTime? _lastZoneChangeTime;
  int _lastZone = 1;

  // Model version info
  String? _currentModelVersion;
  String? _latestModelVersion;
  DateTime? _lastTrainedTimestamp;
  TrainingStatus? _trainingStatus;
  String? _currentRunId;

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _loadModelVersionInfo();
  }

  Future<void> _initializeServices() async {
    // Initialize ML service
    await _mlService.initialize(null);
    
    // Start BLE scanning
    await _bleService.scanAndConnect();
    
    // Subscribe to heart rate stream
    _heartRateSubscription = _bleService.heartRateStream.listen(
      (heartRate) {
        setState(() {
          _currentHeartRate = heartRate;
          _currentZone = _zoneCalculator.calculateZone(heartRate);
          
          if (_isWorkoutActive) {
            _fatigueProbability = _mlService.predictFatigue(
              currentHeartRate: heartRate,
              currentZone: _currentZone,
            );
            
            // Save data
            if (_currentWorkout != null) {
              final data = HeartRateData(
                timestamp: DateTime.now(),
                heartRate: heartRate,
                zone: _currentZone,
                fatigueProbability: _fatigueProbability,
                workoutId: _currentWorkout!.id,
              );
              _storageService.saveHeartRateData(data);
            }
          }
        });
      },
      onError: (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('BLE Error: $error')),
        );
      },
    );
  }

  Future<void> _loadModelVersionInfo() async {
    final version = await _storageService.getLatestModelVersion();
    setState(() {
      _currentModelVersion = version;
    });
  }

  void _startWorkout() {
    if (_isWorkoutActive) {
      _stopWorkout();
      return;
    }

    final workoutId = DateTime.now().millisecondsSinceEpoch.toString();
    final workout = WorkoutSession(
      id: workoutId,
      startTime: DateTime.now(),
    );

    setState(() {
      _isWorkoutActive = true;
      _currentWorkout = workout;
      _lastZoneChangeTime = DateTime.now();
      _lastZone = _currentZone;
    });

    _mlService.startWorkout();

    // Track time in zones
    _zoneTimeTracker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isWorkoutActive) {
        timer.cancel();
        return;
      }

      final now = DateTime.now();
      if (_lastZoneChangeTime != null) {
        final timeInZone = now.difference(_lastZoneChangeTime!);
        if (_currentZone == _lastZone) {
          _currentWorkout?.addTimeInZone(_lastZone, timeInZone);
        } else {
          _lastZoneChangeTime = now;
          _lastZone = _currentZone;
        }
      }

      // Track peak fatigue periods
      if (_isFatigueTrackingActive && _fatigueProbability > Constants.fatigueThreshold) {
        _currentWorkout?.addPeakFatiguePeriod(now);
      }
    });
  }

  void _stopWorkout() {
    setState(() {
      _isWorkoutActive = false;
    });

    _zoneTimeTracker?.cancel();
    _mlService.stopWorkout();

    if (_currentWorkout != null) {
      _currentWorkout!.stop();
      _currentWorkout = null;
    }
  }

  void _toggleFatigueZone() {
    setState(() {
      _isFatigueTrackingActive = !_isFatigueTrackingActive;
      if (_currentWorkout != null) {
        _currentWorkout!.isFatigueTrackingActive = _isFatigueTrackingActive;
      }
    });
  }

  Future<void> _retrainModel() async {
    final runId = await _azureService.retrainModel();
    if (runId != null) {
      setState(() {
        _currentRunId = runId;
        _trainingStatus = TrainingStatus.queued;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Model retraining started. Run ID: $runId')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to start model retraining')),
      );
    }
  }

  Future<void> _checkStatus() async {
    if (_currentRunId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active training run')),
      );
      return;
    }

    final status = await _azureService.checkStatus(_currentRunId!);
    if (status != null) {
      setState(() {
        _trainingStatus = status;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Training status: ${status.displayName}')),
      );
    }
  }

  Future<void> _getLatestModel() async {
    final modelVersion = await _azureService.getLatestModel();
    if (modelVersion != null && modelVersion.downloadUrl != null) {
      // Download model
      final appDir = await _storageService.getModelDirectory();
      final savePath = '${appDir.path}/model_${modelVersion.version}.tflite';
      
      final success = await _azureService.downloadModel(
        modelVersion.downloadUrl!,
        savePath,
      );

      if (success) {
        // Load the new model
        await _mlService.loadModelFromFile(savePath);
        await _storageService.saveModel(File(savePath), modelVersion.version);
        
        setState(() {
          _currentModelVersion = modelVersion.version;
          _latestModelVersion = modelVersion.version;
          _lastTrainedTimestamp = modelVersion.lastTrained;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Model updated successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to download model')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No new model available')),
      );
    }
  }

  @override
  void dispose() {
    _heartRateSubscription?.cancel();
    _zoneTimeTracker?.cancel();
    _bleService.dispose();
    _mlService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Heart Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.pushNamed(context, '/summary');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Heart Rate Display
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'Heart Rate',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentHeartRate?.toString() ?? '--',
                      style: const TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'bpm',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Zone Indicator
            ZoneIndicator(
              zone: _currentZone,
              zoneCalculator: _zoneCalculator,
            ),
            const SizedBox(height: 16),

            // Fatigue Warning
            FatigueWarning(
              isVisible: _isFatigueTrackingActive && _fatigueProbability > Constants.fatigueThreshold,
              fatigueProbability: _fatigueProbability,
            ),
            const SizedBox(height: 16),

            // Control Buttons
            ControlButtons(
              isWorkoutActive: _isWorkoutActive,
              isFatigueTrackingActive: _isFatigueTrackingActive,
              onStartStopWorkout: _startWorkout,
              onStartStopFatigueZone: _toggleFatigueZone,
              onRetrainModel: _retrainModel,
              onCheckStatus: _checkStatus,
              onGetLatestModel: _getLatestModel,
            ),
            const SizedBox(height: 24),

            // Status Labels
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status Information',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildStatusRow(
                      'Training Status',
                      _trainingStatus?.displayName ?? 'N/A',
                    ),
                    _buildStatusRow(
                      'Current Model Version',
                      _currentModelVersion ?? 'N/A',
                    ),
                    _buildStatusRow(
                      'Latest Model Version',
                      _latestModelVersion ?? 'N/A',
                    ),
                    _buildStatusRow(
                      'Last Trained',
                      _lastTrainedTimestamp != null
                          ? _lastTrainedTimestamp!.toString().substring(0, 19)
                          : 'N/A',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.grey),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

