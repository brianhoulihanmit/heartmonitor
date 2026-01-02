class Constants {
  // BLE Heart Rate Service UUIDs
  static const String heartRateServiceUuid = '0000180d-0000-1000-8000-00805f9b34fb';
  static const String heartRateMeasurementCharacteristicUuid = '00002a37-0000-1000-8000-00805f9b34fb';
  
  // Heart Rate Zones (percentage of max HR)
  static const double zone1Min = 0.50;
  static const double zone1Max = 0.60;
  static const double zone2Min = 0.60;
  static const double zone2Max = 0.70;
  static const double zone3Min = 0.70;
  static const double zone3Max = 0.80;
  static const double zone4Min = 0.80;
  static const double zone4Max = 0.90;
  static const double zone5Min = 0.90;
  static const double zone5Max = 1.00;
  
  // Max HR calculation
  static const int defaultAge = 30;
  static int calculateMaxHeartRate(int age) => 220 - age;
  
  // ML Model
  static const String modelPath = 'assets/models/model.tflite';
  static const int rollingAverageWindowSeconds = 30;
  
  // Fatigue detection
  static const double fatigueThreshold = 0.7;
  
  // Azure Function App endpoints
  static const String baseUrl = 'https://your-function-app.azurewebsites.net/api';
  static const String getUploadUrlEndpoint = '/getUploadUrl';
  static const String notifyUploadEndpoint = '/notifyUpload';
  static const String retrainModelEndpoint = '/retrainModel';
  static const String checkStatusEndpoint = '/checkStatus';
  static const String getLatestModelEndpoint = '/getLatestModel';
  
  // Storage
  static const String workoutDataDirectory = 'workout_data';
  static const String modelDirectory = 'models';
}

