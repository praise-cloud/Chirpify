# ==============================================================================
# Chirpify Analytics Platform — Development Environment Root Configuration
# ==============================================================================

# 0. Encryption Tier: KMS Customer Managed Key (Zero-Trust Envelope Encryption)
module "kms" {
  source = "../../modules/kms"

  project_name = var.project_name
  environment  = var.environment
}

# 1. Networking Tier: Multi-AZ VPC with Public & Private Subnets and VPC Endpoints
module "vpc" {
  source = "../../modules/vpc"

  project_name         = var.project_name
  environment          = var.environment
  enable_nat_gateway   = var.use_local_floci ? false : true # Floci emulates endpoints locally; real AWS uses NAT GW
  enable_vpc_endpoints = true
}

# 2. Security Tier: Principle of Least Privilege Security Groups
module "security_groups" {
  source = "../../modules/security_groups"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.vpc.vpc_id
  app_port     = 8000
}

# 3. Buffer Tier: SQS Ingestion Queue with Dead Letter Queue (DLQ) & CMK Encryption
module "sqs" {
  source = "../../modules/sqs"

  project_name = var.project_name
  environment  = var.environment
  kms_key_id   = module.kms.key_arn
}

# 4. Storage Tier: S3 Raw Event Data Lake with Lifecycle Tiering & KMS CMK
module "s3" {
  source = "../../modules/s3"

  project_name = var.project_name
  environment  = var.environment
  kms_key_arn  = module.kms.key_arn
}

# 5. Database Tier: RDS PostgreSQL Multi-AZ with KMS Encryption
module "rds" {
  source = "../../modules/rds"

  project_name          = var.project_name
  environment           = var.environment
  private_subnet_ids    = module.vpc.private_subnet_ids
  rds_security_group_id = module.security_groups.rds_security_group_id
  db_password           = var.db_password
  kms_key_arn           = module.kms.key_arn
  multi_az              = var.use_local_floci ? false : true
}

# 6. Cache Tier: ElastiCache Redis Cluster
module "elasticache" {
  source = "../../modules/elasticache"

  project_name            = var.project_name
  environment             = var.environment
  private_subnet_ids      = module.vpc.private_subnet_ids
  redis_security_group_id = module.security_groups.redis_security_group_id
  num_cache_clusters      = var.use_local_floci ? 1 : 2
}

# 7. Secrets Management Tier: AWS Secrets Manager (Encrypted with KMS CMK)
module "secrets" {
  source = "../../modules/secrets"

  project_name = var.project_name
  environment  = var.environment
  kms_key_arn  = module.kms.key_arn

  secret_values = {
    database_password = var.db_password
    database_user     = "chirpify_user"
    database_name     = "chirpify_analytics"
  }
}

# 8. Ingress Tier: Application Load Balancer
module "alb" {
  source = "../../modules/alb"

  project_name          = var.project_name
  environment           = var.environment
  vpc_id                = module.vpc.vpc_id
  public_subnet_ids     = module.vpc.public_subnet_ids
  alb_security_group_id = module.security_groups.alb_security_group_id
  app_port              = 8000
  health_check_path     = "/healthz"
}

# 9. Ingress Security Tier: AWS WAF v2 Web ACL attached to ALB
module "waf" {
  source = "../../modules/waf"

  project_name = var.project_name
  environment  = var.environment
  alb_arn      = module.alb.arn
}

# 10. Compute Tier: ECS Fargate Serverless Containers (API & Worker with Auto-Scaling)
module "ecs" {
  source = "../../modules/ecs"

  project_name              = var.project_name
  environment               = var.environment
  private_subnet_ids        = module.vpc.private_subnet_ids
  fargate_security_group_id = module.security_groups.fargate_security_group_id
  target_group_arn          = module.alb.target_group_arn

  sqs_queue_url  = module.sqs.main_queue_id
  sqs_queue_arn  = module.sqs.main_queue_arn
  s3_bucket_name = module.s3.bucket_id
  s3_bucket_arn  = module.s3.bucket_arn

  database_host     = module.rds.address
  database_port     = module.rds.port
  database_name     = "chirpify_analytics"
  database_user     = "chirpify_user"
  database_password = var.db_password

  redis_host = module.elasticache.primary_endpoint_address
  redis_port = module.elasticache.port

  kms_key_arn = module.kms.key_arn
  secret_arn  = module.secrets.secret_arn

  api_desired_count    = var.use_local_floci ? 1 : 2
  worker_desired_count = 1
  min_api_capacity     = 2
  max_api_capacity     = 10
  min_worker_capacity  = 1
  max_worker_capacity  = 8
}

# 11. Observability Tier: SRE Golden Signals, CloudWatch Alarms & Dashboard
module "observability" {
  source = "../../modules/observability"

  project_name            = var.project_name
  environment             = var.environment
  alb_arn_suffix          = module.alb.arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  sqs_queue_name          = module.sqs.main_queue_name
  sqs_dlq_name            = module.sqs.dlq_name
  ecs_cluster_name        = module.ecs.cluster_name
  ecs_api_service_name    = module.ecs.api_service_name
  ecs_worker_service_name = module.ecs.worker_service_name
}
