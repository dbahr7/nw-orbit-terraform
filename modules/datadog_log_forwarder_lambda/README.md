# `datadog_log_forwarder_lambda` module

Data-only module that returns information about the Lambda function that is
provisioned in the current AWS account and region for forwarding events to Datadog logs.

The function is manually created using Datadog's CloudFormation stack
and is not managed by Terraform.
