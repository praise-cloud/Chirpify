variable "project_name" {
  type        = string
  description = "Project name prefix"
}

variable "environment" {
  type        = string
  description = "Deployment environment (dev, staging, prod)"
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the KMS Customer Managed Key used to encrypt secrets"
}

variable "secret_values" {
  type        = map(string)
  sensitive   = true
  description = "Key-value map of sensitive application secrets"
}
