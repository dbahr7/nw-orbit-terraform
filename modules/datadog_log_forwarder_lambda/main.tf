locals {
  forwarder_lambda_name_by_account_and_region = {
    # Northwind Development
    "111111111111" = {
      "us-west-2" = "datadog-forwarder-Forwarder-EXAMPLE0001",
    },
    # Northwind Production
    "222222222222" = {
      "eu-west-1" = "datadog-forwarder-Forwarder-EXAMPLE0001",
      "us-west-2" = "DatadogIntegration-ForwarderStack-EXAMPL-Forwarder-EXAMPLE0001",
    },
  }

  current_lambda_name = local.forwarder_lambda_name_by_account_and_region[data.aws_caller_identity.current.account_id][data.aws_region.current.name]
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_lambda_function" "main" {
  function_name = local.current_lambda_name
}
