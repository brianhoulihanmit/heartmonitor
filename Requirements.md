Create system that contains a mobile app that receives data over Bluetooth Low Energy from a heart monitor (COOSPO Bluetooth Heart Rate Monitor Chest Strap H808S, ANT+ BLE HR Monitor Chest).  
The system will:
Reads real-time heart rate from the chest strap (BLE) (uses flutter_reactive_ble package)
Classifies the user into heart rate zones
Detects early fatigue or overexertion using short-term heart rate trends
Flutter UI:
•	Live dashboard:
o	Zone (1–5)
o	“Fatigue rising” warning
•	Post-workout summary:
o	Time spent in each zone
o	Peak fatigue periods
•	Buttons
o	Start/Stop workout
o	Start/Stop Fatigue zone
o	Retrain Model
o	Check Status (Updates Training Status)
o	Get Latest Model
•	Labels
o	Training status: queued/running/succeeded/failed
o	Current model version on device
o	Latest model version in cloud
o	Last trained timestamp
The mobile app will be written in Flutter
The machine learning library used will be Tensorflow
The inference will be done on the mobile device using Tensorflow Lite (tflite_flutter)
The cloud platform will be Azure
The training will be done on the cloud by Azure Machine Learning
The following is model guidance:
Small Dense Neural Network (MLP):
Input (4–6 features)
 → Dense (8 units, ReLU)
 → Dense (4 units, ReLU)
 → Dense (1 unit, Sigmoid)
The data will be stored on the mobile as CSV
The data will be sent to Azure from Flutter using an Azure Function App
The flutter app will get an upload SAS URL from the function app to upload the CSV data to Azure Blob
After the flutter app uploads the CSV to blob storage, the flutter app will notify the function app
Managed identity will be used for Azure to Azure resources
The function app will trigger a retraining of the model
Azure ML will convert the CSV data to parquet files in ADLS
When retraining the model the full data will be used
Azure ML will retrain the model with the full data set and generate a new .tflite file to add to blob storage
Retrain Model button → Function returns 202 + runId
The user will manually hit the “Get Latest Model” button on flutter app to retrieve the latest model from blob storage in Azure.
This app will only be used for a single user.

