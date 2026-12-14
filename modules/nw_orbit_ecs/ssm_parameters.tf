resource "aws_ssm_parameter" "APPSETTINGS_Site_Name" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_Site_Name"
  type  = "String"
  value = var.site_name
}

resource "aws_ssm_parameter" "APPSETTINGS_Server_Name" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_Server_Name"
  type  = "String"
  value = var.server_name
}

resource "aws_ssm_parameter" "APPSETTINGS_Development_Error_Email_Address" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_Development_Error_Email_Address"
  type  = "String"
  value = "platform-team-orbit-errors@example.com"
}

resource "aws_ssm_parameter" "APPSETTINGS_Server_Email_Address" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_Server_Email_Address"
  type  = "String"
  value = "support@orbitplatform.example.com"
}

resource "aws_ssm_parameter" "APPSETTINGS_Server_URL" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_Server_URL"
  type  = "String"
  value = "https://www.${var.domain}"
}

resource "aws_ssm_parameter" "APPSETTINGS_Site_URL" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_Site_URL"
  type  = "String"
  value = "https://www.${var.domain}"
}

resource "aws_ssm_parameter" "APPSETTINGS_SocketIOAddress" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_SocketIOAddress"
  type  = "String"
  value = coalesce(var.socket_io_address, "https://session.${var.domain}")
}

resource "aws_ssm_parameter" "bucket_name" {
  name  = "${var.parameter_store_prefix}BUCKET_NAME"
  type  = "String"
  value = var.bucket_name
}

resource "aws_ssm_parameter" "ALLOWED_ORIGINS" {
  name  = "${var.parameter_store_prefix}ALLOWED_ORIGINS"
  type  = "String"
  value = var.allowed_origins
}

resource "aws_ssm_parameter" "APPSETTINGS_React_App_URL" {
  name = "${var.parameter_store_prefix}APPSETTINGS_React_App_URL"
  type = "String"
  # Initial value used only on first creation of a new env. The actual URL
  # differs per env (dev uses app-<domain>, prod uses www.<domain>) and is
  # managed manually via the console. Do not remove the ignore_changes block.
  value = "https://www.${var.domain}"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "APPSETTINGS_SENTRY_ENVIRONMENT" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_SENTRY_ENVIRONMENT"
  type  = "String"
  value = var.environment
}

resource "aws_ssm_parameter" "DD_ENV" {
  name  = "${var.parameter_store_prefix}DD_ENV"
  type  = "String"
  value = var.environment
}

resource "aws_ssm_parameter" "DD_AGENT_HOST" {
  name  = "${var.parameter_store_prefix}DD_AGENT_HOST"
  type  = "String"
  value = "localhost"
}

# DD_SERVICE is deliberately not a parameter. It is set directly on each 
# container definition in web_service.tf and session_service.tf instead.

# SMTP - static values, same across all environments
resource "aws_ssm_parameter" "SMTP_HOST" {
  name  = "${var.parameter_store_prefix}SMTP_HOST"
  type  = "String"
  value = "smtp.sendgrid.net"
}

resource "aws_ssm_parameter" "SMTP_PORT" {
  name  = "${var.parameter_store_prefix}SMTP_PORT"
  type  = "String"
  value = "587"
}

resource "aws_ssm_parameter" "SMTP_SSL" {
  name  = "${var.parameter_store_prefix}SMTP_SSL"
  type  = "String"
  value = "true"
}

resource "aws_ssm_parameter" "SMTP_USERNAME" {
  name  = "${var.parameter_store_prefix}SMTP_USERNAME"
  type  = "String"
  value = "apikey"
}

# Strings - set manually after provisioning
resource "aws_ssm_parameter" "APPSETTINGS_SAML2_PROVIDER_ID" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_SAML2_PROVIDER_ID"
  type  = "String"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "ASPNET_DECRYPTION_ALG" {
  name  = "${var.parameter_store_prefix}ASPNET_DECRYPTION_ALG"
  type  = "String"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "ASPNET_VALIDATION_ALG" {
  name  = "${var.parameter_store_prefix}ASPNET_VALIDATION_ALG"
  type  = "String"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

# SecureStrings - set manually after provisioning, values never managed by Terraform
resource "aws_ssm_parameter" "APPSETTINGS_SENTRY_DSN" {
  name  = "${var.parameter_store_prefix}APPSETTINGS_SENTRY_DSN"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "ASPNET_DECRYPTION_KEY" {
  name  = "${var.parameter_store_prefix}ASPNET_DECRYPTION_KEY"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "ASPNET_VALIDATION_KEY" {
  name  = "${var.parameter_store_prefix}ASPNET_VALIDATION_KEY"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_OrbitCore_Membership" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_OrbitCore_Membership"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_OrbitCore_Projects" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_OrbitCore_Projects"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_Membership" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_Membership"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_SYSTEM_CONFIGURATION" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_SYSTEM_CONFIGURATION"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_orbitcoreEntities" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_orbitcoreEntities"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_orbitcoreMembershipEntities" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_orbitcoreMembershipEntities"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "DD_DATABASE_PASSWORD" {
  name  = "${var.parameter_store_prefix}DD_DATABASE_PASSWORD"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "SENTRY_DSN" {
  name  = "${var.parameter_store_prefix}SENTRY_DSN"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "SMTP_PASSWORD" {
  name  = "${var.parameter_store_prefix}SMTP_PASSWORD"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "VITE_SENTRY_DSN" {
  name  = "${var.parameter_store_prefix}VITE_SENTRY_DSN"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "VITE_TRANSIFEX_TOKEN" {
  name  = "${var.parameter_store_prefix}VITE_TRANSIFEX_TOKEN"
  type  = "SecureString"
  value = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "docvault_bucket_name" {
  count = var.docvault_enabled ? 1 : 0
  name  = "${var.parameter_store_prefix}DOCVAULT_BUCKET_NAME"
  type  = "String"
  value = var.docvault_bucket_name
}
