variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "alb_arn_suffix" {
  description = "ALB ARN Suffix for CloudWatch metrics"
  type        = string
  default     = ""
}

variable "target_group_arn_suffix" {
  description = "Target Group ARN Suffix for CloudWatch metrics"
  type        = string
  default     = ""
}

variable "sqs_queue_name" {
  description = "Name of the main SQS queue"
  type        = string
}

variable "sqs_dlq_name" {
  description = "Name of the Dead Letter Queue"
  type        = string
}

variable "ecs_cluster_name" {
  type = string
}

variable "ecs_api_service_name" {
  type = string
}

variable "ecs_worker_service_name" {
  type = string
}

variable "alert_email" {
  description = "Optional email address to receive immediate SNS incident alerts"
  type        = string
  default     = ""
}
