"""
Azure ML Training Script for Heart Rate Fatigue Detection Model
This script trains a TensorFlow model and converts it to TensorFlow Lite format.
"""

import os
import pandas as pd
import numpy as np
import tensorflow as tf
from tensorflow import keras
from azure.storage.blob import BlobServiceClient
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient
import argparse

def load_data_from_adls(adls_path):
    """
    Load all parquet files from ADLS and combine them into a single DataFrame.
    """
    # This is a placeholder - actual implementation depends on your ADLS setup
    # You would use Azure Data Lake Storage SDK to read parquet files
    # For now, assuming data is already available locally or in a mounted path
    
    # Example: Read from mounted ADLS path
    parquet_files = []
    for root, dirs, files in os.walk(adls_path):
        for file in files:
            if file.endswith('.parquet'):
                parquet_files.append(os.path.join(root, file))
    
    if not parquet_files:
        raise ValueError("No parquet files found in ADLS path")
    
    # Read and combine all parquet files
    dfs = [pd.read_parquet(f) for f in parquet_files]
    df = pd.concat(dfs, ignore_index=True)
    
    return df

def prepare_features(df):
    """
    Prepare features for training.
    Features: heart_rate, rolling_avg, rate_of_change, time_in_zone, zone, duration
    """
    # Normalize features
    X = df[['heart_rate', 'rolling_avg', 'rate_of_change', 'time_in_zone', 'zone', 'duration']].values
    
    # Normalize each feature
    X[:, 0] = X[:, 0] / 200.0  # heart_rate (assuming max ~200)
    X[:, 1] = X[:, 1] / 200.0  # rolling_avg
    X[:, 2] = X[:, 2] / 10.0   # rate_of_change
    X[:, 3] = X[:, 3] / 3600.0 # time_in_zone (hours)
    X[:, 4] = X[:, 4] / 5.0    # zone (1-5)
    X[:, 5] = X[:, 5] / 3600.0 # duration (hours)
    
    # Target: fatigue_probability (already normalized 0-1)
    y = df['fatigue_probability'].values
    
    return X, y

def create_model(input_dim=6):
    """
    Create the MLP model as specified:
    Input (6 features) → Dense(8, ReLU) → Dense(4, ReLU) → Dense(1, Sigmoid)
    """
    model = keras.Sequential([
        keras.layers.Dense(8, activation='relu', input_shape=(input_dim,)),
        keras.layers.Dense(4, activation='relu'),
        keras.layers.Dense(1, activation='sigmoid')
    ])
    
    model.compile(
        optimizer='adam',
        loss='binary_crossentropy',
        metrics=['accuracy']
    )
    
    return model

def train_model(X_train, y_train, X_val, y_val, epochs=50, batch_size=32):
    """
    Train the model.
    """
    model = create_model(input_dim=X_train.shape[1])
    
    # Train the model
    history = model.fit(
        X_train, y_train,
        validation_data=(X_val, y_val),
        epochs=epochs,
        batch_size=batch_size,
        verbose=1
    )
    
    return model, history

def convert_to_tflite(model, output_path):
    """
    Convert TensorFlow model to TensorFlow Lite format.
    """
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    tflite_model = converter.convert()
    
    with open(output_path, 'wb') as f:
        f.write(tflite_model)
    
    print(f"Model converted to TFLite and saved to {output_path}")

def upload_to_blob(file_path, container_name, blob_name, connection_string):
    """
    Upload the TFLite model to Azure Blob Storage.
    """
    blob_service_client = BlobServiceClient.from_connection_string(connection_string)
    blob_client = blob_service_client.get_blob_client(container=container_name, blob=blob_name)
    
    with open(file_path, "rb") as data:
        blob_client.upload_blob(data, overwrite=True)
    
    print(f"Model uploaded to blob: {container_name}/{blob_name}")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--adls-path', type=str, required=True, help='Path to ADLS parquet files')
    parser.add_argument('--output-dir', type=str, default='./outputs', help='Output directory for model')
    parser.add_argument('--epochs', type=int, default=50, help='Number of training epochs')
    parser.add_argument('--batch-size', type=int, default=32, help='Batch size')
    parser.add_argument('--blob-connection-string', type=str, help='Blob storage connection string')
    parser.add_argument('--blob-container', type=str, default='models', help='Blob container name')
    
    args = parser.parse_args()
    
    # Load data
    print("Loading data from ADLS...")
    df = load_data_from_adls(args.adls_path)
    print(f"Loaded {len(df)} samples")
    
    # Prepare features
    print("Preparing features...")
    X, y = prepare_features(df)
    
    # Split data (80% train, 20% validation)
    split_idx = int(len(X) * 0.8)
    X_train, X_val = X[:split_idx], X[split_idx:]
    y_train, y_val = y[:split_idx], y[split_idx:]
    
    # Train model
    print("Training model...")
    model, history = train_model(
        X_train, y_train, X_val, y_val,
        epochs=args.epochs,
        batch_size=args.batch_size
    )
    
    # Generate version based on timestamp
    import datetime
    version = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    
    # Convert to TFLite
    os.makedirs(args.output_dir, exist_ok=True)
    tflite_path = os.path.join(args.output_dir, f'model_{version}.tflite')
    print("Converting to TFLite...")
    convert_to_tflite(model, tflite_path)
    
    # Upload to blob storage if connection string provided
    if args.blob_connection_string:
        blob_name = f'model_{version}.tflite'
        print("Uploading to blob storage...")
        upload_to_blob(
            tflite_path,
            args.blob_container,
            blob_name,
            args.blob_connection_string
        )
    
    print("Training completed successfully!")

if __name__ == '__main__':
    main()

