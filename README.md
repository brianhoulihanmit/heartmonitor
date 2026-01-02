# Heart Monitor Flutter App

A Flutter mobile application that connects to a BLE heart rate monitor (COOSPO H808S), classifies heart rate zones, and detects fatigue using TensorFlow Lite machine learning.

## Features

- **Real-time Heart Rate Monitoring**: Connects to COOSPO H808S heart rate monitor via Bluetooth Low Energy
- **Heart Rate Zone Classification**: Automatically classifies heart rate into 5 zones (Recovery, Aerobic, Aerobic Endurance, Anaerobic, Maximum Effort)
- **Fatigue Detection**: Uses TensorFlow Lite to detect early fatigue or overexertion based on heart rate trends
- **Workout Tracking**: Records workout sessions with time spent in each zone
- **Cloud Integration**: Uploads workout data to Azure Blob Storage and triggers model retraining
- **Model Management**: Downloads and updates the latest ML model from Azure

## Project Structure

```
heartmonitor/
├── lib/
│   ├── main.dart                 # App entry point
│   ├── models/                   # Data models
│   │   ├── heart_rate_data.dart
│   │   ├── workout_session.dart
│   │   └── model_version.dart
│   ├── services/                 # Business logic services
│   │   ├── ble_service.dart      # BLE connectivity
│   │   ├── ml_service.dart       # ML inference
│   │   ├── storage_service.dart  # Local storage
│   │   └── azure_service.dart    # Azure API client
│   ├── screens/                   # UI screens
│   │   ├── dashboard_screen.dart
│   │   └── summary_screen.dart
│   ├── widgets/                  # Reusable widgets
│   │   ├── zone_indicator.dart
│   │   ├── fatigue_warning.dart
│   │   └── control_buttons.dart
│   └── utils/                    # Utilities
│       ├── zone_calculator.dart
│       └── constants.dart
├── azure-functions/              # Azure Function App code
│   ├── GetUploadUrl/
│   ├── NotifyUpload/
│   ├── RetrainModel/
│   ├── CheckStatus/
│   └── GetLatestModel/
├── azure-ml/                     # Azure ML training scripts
│   ├── train_model.py
│   ├── convert_csv_to_parquet.py
│   └── pipeline.yml
└── assets/models/                # TensorFlow Lite model files
```

## Setup Instructions

### Prerequisites

- Flutter SDK (3.9.2 or later)
- Dart SDK (3.9.2 or later)
- Android Studio / Xcode for mobile development
- Azure account with:
  - Azure Function App
  - Azure Blob Storage
  - Azure Machine Learning workspace
  - Azure Data Lake Storage (ADLS)

### Flutter App Setup

1. **Install Dependencies**
   ```bash
   flutter pub get
   ```

2. **Configure Azure Endpoints**
   - Update `lib/utils/constants.dart` with your Azure Function App base URL
   - Update Azure Function keys if using function-level authentication

3. **Add Initial Model** (Optional)
   - Place a TensorFlow Lite model file in `assets/models/model.tflite`
   - The app will work without an initial model, but ML features won't function until a model is downloaded

4. **Configure Permissions**
   - Android: Permissions are already configured in `AndroidManifest.xml`
   - iOS: Permissions are already configured in `Info.plist`

5. **Run the App**
   ```bash
   flutter run
   ```

### Azure Function App Setup

1. **Deploy Functions**
   - Deploy the functions in `azure-functions/` to your Azure Function App
   - Ensure Python runtime is configured

2. **Configure Environment Variables**
   - `AzureWebJobsStorage`: Blob storage connection string
   - `AZURE_ML_SUBSCRIPTION_ID`: Azure subscription ID
   - `AZURE_ML_RESOURCE_GROUP`: Resource group name
   - `AZURE_ML_WORKSPACE_NAME`: ML workspace name

3. **Set Up Managed Identity**
   - Enable managed identity on the Function App
   - Grant necessary permissions to access Blob Storage and Azure ML

4. **Create Blob Containers**
   - `workout-data`: For storing CSV workout files
   - `models`: For storing TensorFlow Lite model files

### Azure ML Setup

1. **Create ML Workspace**
   - Set up Azure Machine Learning workspace
   - Configure compute resources

2. **Register Pipeline**
   - Register the pipeline defined in `azure-ml/pipeline.yml`
   - Configure data stores for Blob Storage and ADLS

3. **Set Up Training Environment**
   - Create a Python environment with required packages:
     - tensorflow
     - pandas
     - azure-storage-blob
     - azure-ai-ml
     - azure-identity

## Usage

### Starting a Workout

1. Ensure the heart rate monitor is powered on and nearby
2. Open the app - it will automatically scan and connect to the monitor
3. Tap "Start Workout" to begin recording
4. Tap "Start Fatigue Zone" to enable fatigue detection

### Viewing Summary

1. After completing a workout, tap the history icon in the app bar
2. View time spent in each zone and peak fatigue periods

### Model Management

1. **Retrain Model**: Tap "Retrain Model" to trigger cloud retraining
2. **Check Status**: Tap "Check Status" to see training progress
3. **Get Latest Model**: Tap "Get Latest Model" to download and update the model

## Model Architecture

The ML model is a small dense neural network (MLP):
- Input: 6 features (heart rate, rolling average, rate of change, time in zone, zone number, workout duration)
- Hidden Layer 1: 8 units, ReLU activation
- Hidden Layer 2: 4 units, ReLU activation
- Output: 1 unit, Sigmoid activation (fatigue probability)

## Heart Rate Zones

Zones are calculated based on percentage of maximum heart rate (220 - age):
- **Zone 1 (Recovery)**: 50-60% of max HR
- **Zone 2 (Aerobic)**: 60-70% of max HR
- **Zone 3 (Aerobic Endurance)**: 70-80% of max HR
- **Zone 4 (Anaerobic)**: 80-90% of max HR
- **Zone 5 (Maximum Effort)**: 90-100% of max HR

## Data Flow

1. Heart rate data is collected from BLE device
2. Data is classified into zones and analyzed for fatigue
3. Data is stored locally as CSV files
4. CSV files are uploaded to Azure Blob Storage
5. Azure ML pipeline converts CSV to Parquet and trains model
6. Trained model (TFLite) is uploaded back to Blob Storage
7. App downloads and updates the model

## Troubleshooting

### BLE Connection Issues
- Ensure Bluetooth is enabled on the device
- Check that the heart rate monitor is powered on and in range
- Grant location permissions (required for BLE on Android)

### ML Model Issues
- Ensure a model file exists in `assets/models/` or download one using "Get Latest Model"
- Check that the model file is valid TensorFlow Lite format

### Azure Integration Issues
- Verify Azure Function App is deployed and running
- Check environment variables are configured correctly
- Ensure managed identity has proper permissions

## License

[Add your license here]
