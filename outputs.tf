# VPC & Networking Outputs
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

# ALB Outputs
output "alb_dns_name" {
  description = "DNS name of the load balancer"
  value       = module.alb.alb_dns_name
}

output "alb_arn" {
  description = "ARN of the load balancer"
  value       = module.alb.alb_arn
}

# ECS Cluster Outputs
output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.ecs.ecs_cluster_name
}

output "ecs_cluster_arn" {
  description = "ECS cluster ARN"
  value       = module.ecs.ecs_cluster_arn
}

# ECS Services
output "sara_app_service_name" {
  description = "sara_app ECS service name"
  value       = module.ecs.sara_app_service_name
}

output "sara_api_service_name" {
  description = "sara_api ECS service name"
  value       = module.ecs.sara_api_service_name
}

output "sara_rag_service_name" {
  description = "sara_rag ECS service name"
  value       = module.ecs.sara_rag_service_name
}

output "neo4j_service_name" {
  description = "Neo4j ECS service name"
  value       = module.ecs.neo4j_service_name
}

# ECR Outputs
output "sara_app_ecr_repository_url" {
  description = "ECR repository URL for sara_app"
  value       = module.ecr.sara_app_repository_url
}

output "sara_api_ecr_repository_url" {
  description = "ECR repository URL for sara_api"
  value       = module.ecr.sara_api_repository_url
}

output "sara_rag_ecr_repository_url" {
  description = "ECR repository URL for sara_rag"
  value       = module.ecr.sara_rag_repository_url
}

# RDS Outputs
output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = module.rds.rds_endpoint
  sensitive   = true
}

output "rds_address" {
  description = "RDS PostgreSQL address"
  value       = module.rds.rds_address
}

output "rds_port" {
  description = "RDS PostgreSQL port"
  value       = module.rds.rds_port
}

output "rds_database_name" {
  description = "RDS database name"
  value       = module.rds.rds_database_name
}

# EFS Outputs
output "efs_file_system_id" {
  description = "EFS file system ID for Neo4j"
  value       = module.efs.efs_file_system_id
}

output "efs_mount_target_ids" {
  description = "EFS mount target IDs"
  value       = module.efs.efs_mount_target_ids
}

# Secrets Manager Outputs
output "rds_secret_arn" {
  description = "ARN of RDS password secret in Secrets Manager"
  value       = module.rds.rds_password_secret_arn
}

output "neo4j_secret_arn" {
  description = "ARN of Neo4j password secret in Secrets Manager"
  value       = module.ecs.neo4j_password_secret_arn
}

# SSM Parameter Store Outputs
output "rds_connection_string_parameter" {
  description = "SSM Parameter Store parameter for RDS connection string"
  value       = module.rds.rds_connection_string_parameter
}

# Access Information
output "access_information" {
  description = "Access information for deployed services"
  value = {
    alb_url         = "http://${module.alb.alb_dns_name}"
    app_url         = "http://${module.alb.alb_dns_name}"
    api_url         = "http://${module.alb.alb_dns_name}/api"
    rag_url         = "http://${module.alb.alb_dns_name}/rag"
    rds_host        = module.rds.rds_address
    rds_port        = module.rds.rds_port
    neo4j_host      = "sara-neo4j-service"
    neo4j_bolt_port = var.neo4j_port
  }
}
