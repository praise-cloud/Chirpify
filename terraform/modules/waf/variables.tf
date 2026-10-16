variable "project_name" {
  type        = string
  description = "Project name prefix"
}

variable "environment" {
  type        = string
  description = "Deployment environment (dev, staging, prod)"
}

variable "alb_arn" {
  type        = string
  description = "ARN of the Application Load Balancer to protect"
}

variable "rate_limit_per_five_minutes" {
  type        = number
  default     = 2000
  description = "Maximum number of requests allowed per IP within a 5-minute sliding window"
}
