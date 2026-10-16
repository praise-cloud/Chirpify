variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "fargate_security_group_id" {
  type = string
}

variable "target_group_arn" {
  type = string
}

variable "api_image" {
  type    = string
  default = "chirpify-api:latest"
}

variable "worker_image" {
  type    = string
  default = "chirpify-worker:latest"
}

variable "app_port" {
  type    = number
  default = 8000
}

variable "sqs_queue_url" {
  type = string
}

variable "sqs_queue_arn" {
  type = string
}

variable "s3_bucket_name" {
  type = string
}

variable "s3_bucket_arn" {
  type = string
}

variable "database_host" {
  type = string
}

variable "database_port" {
  type = number
}

variable "database_name" {
  type = string
}

variable "database_user" {
  type = string
}

variable "database_password" {
  type      = string
  sensitive = true
}

variable "redis_host" {
  type = string
}

variable "redis_port" {
  type = number
}

variable "api_desired_count" {
  type    = number
  default = 2
}

variable "worker_desired_count" {
  type    = number
  default = 1
}

variable "kms_key_arn" {
  description = "Optional KMS Key ARN for decrypting secrets"
  type        = string
  default     = null
}

variable "secret_arn" {
  description = "Optional Secrets Manager ARN for fetching credentials"
  type        = string
  default     = null
}

variable "min_api_capacity" {
  description = "Minimum number of API tasks for auto-scaling"
  type        = number
  default     = 2
}

variable "max_api_capacity" {
  description = "Maximum number of API tasks for auto-scaling during traffic spikes"
  type        = number
  default     = 10
}

variable "min_worker_capacity" {
  description = "Minimum number of worker tasks for auto-scaling"
  type        = number
  default     = 1
}

variable "max_worker_capacity" {
  description = "Maximum number of worker tasks for auto-scaling during queue backlogs"
  type        = number
  default     = 8
}

