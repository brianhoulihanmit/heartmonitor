import 'dart:io';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../utils/constants.dart';

class MlService {
  Interpreter? _interpreter;
  bool _isInitialized = false;
  final List<int> _recentHeartRates = [];
  DateTime? _workoutStartTime;
  int _currentZone = 1;
  double _timeInCurrentZone = 0.0;
  DateTime? _lastUpdateTime;

  Future<bool> initialize(String? modelPath) async {
    try {
      if (modelPath == null) {
        // Try to load from assets
        _interpreter = await Interpreter.fromAsset(Constants.modelPath);
      } else {
        // Load from file path
        final file = File(modelPath);
        if (await file.exists()) {
          _interpreter = Interpreter.fromFile(file);
        } else {
          return false;
        }
      }
      
      _isInitialized = _interpreter != null;
      return _isInitialized;
    } catch (e) {
      print('Error initializing ML model: $e');
      _isInitialized = false;
      return false;
    }
  }

  Future<bool> loadModelFromFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return false;
      }
      _interpreter = Interpreter.fromFile(file);
      _isInitialized = _interpreter != null;
      return _isInitialized;
    } catch (e) {
      print('Error loading model from file: $e');
      _isInitialized = false;
      return false;
    }
  }

  void startWorkout() {
    _workoutStartTime = DateTime.now();
    _recentHeartRates.clear();
    _timeInCurrentZone = 0.0;
    _lastUpdateTime = DateTime.now();
  }

  void stopWorkout() {
    _workoutStartTime = null;
    _recentHeartRates.clear();
  }

  double predictFatigue({
    required int currentHeartRate,
    required int currentZone,
  }) {
    if (!_isInitialized || _interpreter == null) {
      return 0.0;
    }

    final now = DateTime.now();
    
    // Update time in current zone
    if (_lastUpdateTime != null) {
      final timeDiff = now.difference(_lastUpdateTime!).inSeconds;
      if (_currentZone == currentZone) {
        _timeInCurrentZone += timeDiff;
      } else {
        _timeInCurrentZone = 0.0;
        _currentZone = currentZone;
      }
    }
    _lastUpdateTime = now;

    // Update recent heart rates
    _recentHeartRates.add(currentHeartRate);
    final windowSize = Constants.rollingAverageWindowSeconds;
    if (_recentHeartRates.length > windowSize) {
      _recentHeartRates.removeAt(0);
    }

    // Calculate features
    final rollingAverage = _recentHeartRates.isEmpty
        ? currentHeartRate.toDouble()
        : _recentHeartRates.reduce((a, b) => a + b) / _recentHeartRates.length;

    // Rate of change (trend)
    double rateOfChange = 0.0;
    if (_recentHeartRates.length >= 2) {
      final recent = _recentHeartRates.sublist(_recentHeartRates.length - 10);
      if (recent.length >= 2) {
        rateOfChange = (recent.last - recent.first) / recent.length;
      }
    }

    final workoutDuration = _workoutStartTime != null
        ? now.difference(_workoutStartTime!).inSeconds.toDouble()
        : 0.0;

    // Prepare input features (normalize)
    // Features: [heart_rate, rolling_avg, rate_of_change, time_in_zone, zone, duration]
    final input = [
      [
        currentHeartRate / 200.0, // Normalize HR (assuming max ~200)
        rollingAverage / 200.0,
        rateOfChange / 10.0, // Normalize rate of change
        _timeInCurrentZone / 3600.0, // Normalize time in zone (hours)
        currentZone / 5.0, // Normalize zone (1-5)
        workoutDuration / 3600.0, // Normalize duration (hours)
      ]
    ];

    // Run inference
    final output = List.filled(1, 0.0).reshape([1, 1]);
    _interpreter!.run(input, output);

    return output[0][0].clamp(0.0, 1.0);
  }

  bool isInitialized() => _isInitialized;

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isInitialized = false;
  }
}

