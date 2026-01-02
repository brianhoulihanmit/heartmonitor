import logging
import azure.functions as func
from azure.storage.blob import BlobServiceClient, generate_blob_sas, BlobSasPermissions
from datetime import datetime, timedelta
import os
import json

def main(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('GetUploadUrl function processed a request.')

    workout_id = req.params.get('workoutId')
    if not workout_id:
        return func.HttpResponse(
            "Please provide a workoutId parameter",
            status_code=400
        )

    # Get connection string from environment variable
    connection_string = os.environ.get('AzureWebJobsStorage')
    if not connection_string:
        return func.HttpResponse(
            "Storage connection string not configured",
            status_code=500
        )

    try:
        blob_service_client = BlobServiceClient.from_connection_string(connection_string)
        container_name = "workout-data"
        blob_name = f"{workout_id}.csv"

        # Generate SAS URL with 1 hour expiry
        sas_token = generate_blob_sas(
            account_name=blob_service_client.account_name,
            container_name=container_name,
            blob_name=blob_name,
            account_key=blob_service_client.credential.account_key,
            permission=BlobSasPermissions(write=True, create=True),
            expiry=datetime.utcnow() + timedelta(hours=1)
        )

        blob_url = f"https://{blob_service_client.account_name}.blob.core.windows.net/{container_name}/{blob_name}?{sas_token}"

        return func.HttpResponse(
            json.dumps({"uploadUrl": blob_url}),
            status_code=200,
            mimetype="application/json"
        )
    except Exception as e:
        logging.error(f"Error generating upload URL: {str(e)}")
        return func.HttpResponse(
            f"Error generating upload URL: {str(e)}",
            status_code=500
        )

