# ------------------------------------------------------------------------------
# AWS Secrets Manager Secret (Encrypted with KMS Customer Managed Key)
# ------------------------------------------------------------------------------
resource "aws_secretsmanager_secret" "app_secrets" {
  name                    = "${var.project_name}/${var.environment}/credentials"
  description             = "Database and cache credentials for Chirpify ${var.environment}"
  kms_key_id              = var.kms_key_arn
  recovery_window_in_days = var.environment == "dev" ? 0 : 30

  tags = {
    Name        = "${var.project_name}-${var.environment}-secrets"
    Environment = var.environment
    ManagedBy   = "Terraform"
    Security    = "ZeroTrust-SecretsManager"
  }
}

# ------------------------------------------------------------------------------
# Secret Version (JSON Payload containing key-value secrets)
# ------------------------------------------------------------------------------
resource "aws_secretsmanager_secret_version" "app_secrets" {
  secret_id     = aws_secretsmanager_secret.app_secrets.id
  secret_string = jsonencode(var.secret_values)
}
