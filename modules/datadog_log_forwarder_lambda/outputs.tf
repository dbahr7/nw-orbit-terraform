output "name" {
  value       = local.current_lambda_name
  description = "Name of the Lambda function provisioned in the given environment that forwards events to Datadog logs."
}

output "arn" {
  value       = data.aws_lambda_function.main.arn
  description = "ARN of the Lambda function provisioned in the given environment that forwards events to Datadog logs."
}
