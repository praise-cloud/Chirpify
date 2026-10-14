output "alerts_topic_arn" {
  description = "The ARN of the SNS topic for alarms"
  value       = aws_sns_topic.alerts.arn
}

output "dashboard_name" {
  description = "The name of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}
