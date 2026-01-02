"""
Script to convert CSV files from Blob Storage to Parquet format in ADLS.
"""

import os
import pandas as pd
from azure.storage.blob import BlobServiceClient
from azure.identity import DefaultAzureCredential
import argparse

def convert_csv_to_parquet(input_container, output_adls_path, connection_string=None):
    """
    Read all CSV files from Blob Storage container and convert to Parquet in ADLS.
    """
    if connection_string:
        blob_service_client = BlobServiceClient.from_connection_string(connection_string)
    else:
        # Use managed identity
        account_url = os.environ.get('AZURE_STORAGE_ACCOUNT_URL')
        credential = DefaultAzureCredential()
        blob_service_client = BlobServiceClient(account_url=account_url, credential=credential)
    
    container_client = blob_service_client.get_container_client(input_container)
    
    # List all CSV files
    csv_files = [blob.name for blob in container_client.list_blobs() if blob.name.endswith('.csv')]
    
    if not csv_files:
        print("No CSV files found in container")
        return
    
    print(f"Found {len(csv_files)} CSV files")
    
    # Read and combine all CSV files
    dfs = []
    for csv_file in csv_files:
        print(f"Reading {csv_file}...")
        blob_client = container_client.get_blob_client(csv_file)
        df = pd.read_csv(blob_client.download_blob())
        dfs.append(df)
    
    # Combine all dataframes
    combined_df = pd.concat(dfs, ignore_index=True)
    print(f"Combined dataset: {len(combined_df)} rows")
    
    # Ensure output directory exists
    os.makedirs(output_adls_path, exist_ok=True)
    
    # Save as Parquet
    output_file = os.path.join(output_adls_path, 'workout_data.parquet')
    combined_df.to_parquet(output_file, index=False)
    print(f"Saved parquet file to {output_file}")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--input-container', type=str, required=True, help='Blob storage container name')
    parser.add_argument('--output-adls-path', type=str, required=True, help='ADLS output path')
    parser.add_argument('--connection-string', type=str, help='Blob storage connection string (optional, uses managed identity if not provided)')
    
    args = parser.parse_args()
    
    convert_csv_to_parquet(
        args.input_container,
        args.output_adls_path,
        args.connection_string
    )

if __name__ == '__main__':
    main()

