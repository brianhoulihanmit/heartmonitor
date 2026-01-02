import logging
import azure.functions as func
from azure.ai.ml import MLClient
from azure.identity import DefaultAzureCredential
import os
import json

def main(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('NotifyUpload function processed a request.')

    try:
        req_body = req.get_json()
        workout_id = req_body.get('workoutId')

        if not workout_id:
            return func.HttpResponse(
                "Please provide workoutId in request body",
                status_code=400
            )

        # Get Azure ML workspace details from environment variables
        subscription_id = os.environ.get('AZURE_ML_SUBSCRIPTION_ID')
        resource_group = os.environ.get('AZURE_ML_RESOURCE_GROUP')
        workspace_name = os.environ.get('AZURE_ML_WORKSPACE_NAME')

        if not all([subscription_id, resource_group, workspace_name]):
            return func.HttpResponse(
                "Azure ML configuration not complete",
                status_code=500
            )

        # Trigger Azure ML pipeline using managed identity
        credential = DefaultAzureCredential()
        ml_client = MLClient(
            credential=credential,
            subscription_id=subscription_id,
            resource_group_name=resource_group,
            workspace_name=workspace_name
        )

        # Trigger the retraining pipeline
        # This assumes you have a pipeline job registered in Azure ML
        pipeline_job = ml_client.jobs.create_or_update(
            # Pipeline job definition would go here
            # This is a placeholder - actual implementation depends on your pipeline setup
        )

        return func.HttpResponse(
            json.dumps({"status": "success", "jobId": pipeline_job.id}),
            status_code=200,
            mimetype="application/json"
        )
    except Exception as e:
        logging.error(f"Error notifying upload: {str(e)}")
        return func.HttpResponse(
            f"Error: {str(e)}",
            status_code=500
        )

