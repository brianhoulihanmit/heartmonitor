import logging
import azure.functions as func
from azure.ai.ml import MLClient
from azure.identity import DefaultAzureCredential
import os
import json

def main(req: func.HttpRequest) -> func.HttpResponse:
    logging.info('CheckStatus function processed a request.')

    run_id = req.route_params.get('runId')
    if not run_id:
        return func.HttpResponse(
            "Please provide a runId in the route",
            status_code=400
        )

    try:
        # Get Azure ML workspace details from environment variables
        subscription_id = os.environ.get('AZURE_ML_SUBSCRIPTION_ID')
        resource_group = os.environ.get('AZURE_ML_RESOURCE_GROUP')
        workspace_name = os.environ.get('AZURE_ML_WORKSPACE_NAME')

        if not all([subscription_id, resource_group, workspace_name]):
            return func.HttpResponse(
                "Azure ML configuration not complete",
                status_code=500
            )

        credential = DefaultAzureCredential()
        ml_client = MLClient(
            credential=credential,
            subscription_id=subscription_id,
            resource_group_name=resource_group,
            workspace_name=workspace_name
        )

        # Get job status
        job = ml_client.jobs.get(run_id)
        
        status_map = {
            "Queued": "queued",
            "NotStarted": "queued",
            "Starting": "running",
            "Preparing": "running",
            "Provisioning": "running",
            "Running": "running",
            "Finalizing": "running",
            "CancelRequested": "failed",
            "Canceled": "failed",
            "Failed": "failed",
            "Completed": "succeeded"
        }

        status = status_map.get(job.status, "unknown")

        return func.HttpResponse(
            json.dumps({"status": status, "runId": run_id}),
            status_code=200,
            mimetype="application/json"
        )
    except Exception as e:
        logging.error(f"Error checking status: {str(e)}")
        return func.HttpResponse(
            f"Error: {str(e)}",
            status_code=500
        )

