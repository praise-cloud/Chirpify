# ------------------------------------------------------------------------------
# SNS Topic: SRE Incident Alerting Channel
# ------------------------------------------------------------------------------
resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-${var.environment}-alerts-topic"

  tags = {
    Name        = "${var.project_name}-${var.environment}-alerts-topic"
    Environment = var.environment
  }
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alert_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ------------------------------------------------------------------------------
# CloudWatch Alarm: ALB HTTP 5XX Spikes (Error Rate Golden Signal)
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  alarm_name          = "${var.project_name}-${var.environment}-alb-5xx-spike"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60 # 1 minute evaluation
  statistic           = "Sum"
  threshold           = 5
  alarm_description   = "Triggered when backend containers return >= 5 HTTP 5xx errors in 1 minute"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
  }
}

# ------------------------------------------------------------------------------
# CloudWatch Alarm: P99 Latency Degradation (Latency Golden Signal)
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "alb_p99_latency" {
  alarm_name          = "${var.project_name}-${var.environment}-alb-high-p99-latency"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  extended_statistic  = "p99"
  threshold           = 0.500 # 500 milliseconds
  alarm_description   = "Triggered when API P99 latency exceeds 500ms for 2 consecutive minutes"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
  }
}

# ------------------------------------------------------------------------------
# CloudWatch Alarm: SQS Backlog / Worker Lag (Saturation Golden Signal)
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "sqs_queue_depth" {
  alarm_name          = "${var.project_name}-${var.environment}-sqs-queue-buildup"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Maximum"
  threshold           = 500 # Queue holds > 500 unprocessed messages
  alarm_description   = "Triggered when SQS messages build up, indicating workers are starved or falling behind"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    QueueName = var.sqs_queue_name
  }
}

# ------------------------------------------------------------------------------
# CloudWatch Alarm: Dead Letter Queue (DLQ) Poison Pill Alert
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "sqs_dlq_messages" {
  alarm_name          = "${var.project_name}-${var.environment}-sqs-dlq-poison-pill"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Maximum"
  threshold           = 0 # Alert immediately if ANY message lands in DLQ
  alarm_description   = "CRITICAL: Poison-pill messages detected in DLQ! Worker failed processing 3 times"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    QueueName = var.sqs_dlq_name
  }
}

# ------------------------------------------------------------------------------
# CloudWatch Alarm: ECS Task CPU Saturation
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "ecs_cpu" {
  alarm_name          = "${var.project_name}-${var.environment}-ecs-cpu-high"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Triggered when ECS API container average CPU exceeds 80% for 2 minutes"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_api_service_name
  }
}

# ------------------------------------------------------------------------------
# CloudWatch Operational Dashboard: Single-Pane-of-Glass Monitoring
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-${var.environment}-operational-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix, { stat = "Sum", color = "#1f77b4" }],
            [".", "HTTPCode_Target_5XX_Count", ".", ".", { stat = "Sum", color = "#d62728" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "API Ingestion Traffic (Req/min) & 5XX Server Errors"
          period  = 60
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.alb_arn_suffix, { stat = "p50", color = "#2ca02c" }],
            ["...", { stat = "p95", color = "#ff7f0e" }],
            ["...", { stat = "p99", color = "#d62728" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "API Latency Percentiles (P50, P95, P99 in seconds)"
          period  = 60
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.sqs_queue_name, { stat = "Maximum", color = "#1f77b4" }],
            [".", "ApproximateNumberOfMessagesVisible", "QueueName", var.sqs_dlq_name, { stat = "Maximum", color = "#d62728" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "SQS Queue Backlog & Dead Letter Queue (DLQ) Count"
          period  = 60
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_api_service_name, { color = "#1f77b4" }],
            [".", "MemoryUtilization", ".", ".", ".", ".", { color = "#ff7f0e" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "ECS Fargate Container Resource Utilization (CPU & RAM %)"
          period  = 60
        }
      }
    ]
  })
}
