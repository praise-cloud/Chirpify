output "alb_dns_name" {
  description = "The public DNS endpoint of the Application Load Balancer"
  value       = module.alb.dns_name
}

output "sqs_main_queue_url" {
  description = "URL of the main event ingestion queue"
  value       = module.sqs.main_queue_id
}

output "sqs_dlq_url" {
  description = "URL of the Dead Letter Queue for failed events"
  value       = module.sqs.dlq_id
}

output "s3_raw_events_bucket" {
  description = "Name of the S3 Data Lake bucket"
  value       = module.s3.bucket_id
}

output "rds_endpoint" {
  description = "Endpoint address for PostgreSQL"
  value       = module.rds.endpoint
}

output "redis_endpoint" {
  description = "Primary endpoint address for Redis"
  value       = module.elasticache.primary_endpoint_address
}

output "alerts_sns_topic_arn" {
  description = "ARN of the SNS topic for SRE alerts"
  value       = module.observability.alerts_topic_arn
}

output "cloudwatch_dashboard_name" {
  description = "Name of the CloudWatch operational dashboard"
  value       = module.observability.dashboard_name
}

output "kms_key_arn" {
  description = "ARN of the KMS Customer Managed Key"
  value       = module.kms.key_arn
}

output "waf_web_acl_arn" {
  description = "ARN of the WAF Web ACL protecting the ALB"
  value       = module.waf.web_acl_arn
}

output "secrets_manager_secret_arn" {
  description = "ARN of the Secrets Manager database credentials"
  value       = module.secrets.secret_arn
}

