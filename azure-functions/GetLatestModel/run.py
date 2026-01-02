import logging
import azure.functions as func
from azure.storage.blob import BlobServiceClient, generate_blob_sas, BlobSasPermissions
from datetime import datetime, timedelta
import os
import json

def main(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('GetLatestModel function processed a request.')

    # Get connection string from environment variable
    connection_string = os.environ.get('AzureWebJobsStorage')
    if not connection_string:
        return func.HttpResponse(
            "Storage connection string not configured",
            status_code=500
        )

    try:
        blob_service_client = BlobServiceClient.from_connection_string(connection_string)
        container_name = "models"

        # List all model files and get the latest one
        container_client = blob_service_client.get_container_client(container_name)
        blobs = container_client.list_blobs(name_starts_with="model_")
        
        latest_blob = None
        latest_time = None

        for blob in blobs:
            if blob.name.endswith('.tflite'):
                if latest_time is None or blob.last_modified > latest_time:
                    latest_time = blob.last_modified
                    latest_blob = blob

        if not latest_blob:
            return func.HttpResponse(
                json.dumps({"error": "No model found"}),
                status_code=404,
                mimetype="application/json"
            )

        # Extract version from filename (model_version.tflite)
        version = latest_blob.name.replace('model_', '').replace('.tflite', '')

        # Generate SAS URL with 1 hour expiry
        sas_token = generate_blob_sas(
            account_name=blob_service_client.account_name,
            container_name=container_name,
            blob_name=latest_blob.name,
            account_key=blob_service_client.credential.account_key,
            permission=BlobSasPermissions(read=True),
            expiry=datetime.utcnow() + timedelta(hours=1)
        )

        download_url = f"https://{blob_service_client.account_name}.blob.core.windows.net/{container_name}/{latest_blob.name}?{sas_token}"

        return func.HttpResponse(
            json.dumps({
                "version": version,
                "lastTrained": latest_blob.last_modified.isoformat(),
                "downloadUrl": download_url
            }),
            status_code=200,
            mimetype="application/json"
        )
    except Exception as e:
        logging.error(f"Error getting latest model: {str(e)}")
        return func.HttpResponse(
            f"Error: {str(e)}",
            status_code=500
        )

