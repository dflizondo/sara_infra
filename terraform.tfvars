# AWS & Environment Configuration
aws_region   = "us-east-1"
environment  = "dev"
project_name = "sara"

# VPC & Networking Configuration
vpc_cidr              = "10.0.0.0/16"
public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs  = ["10.0.10.0/24", "10.0.11.0/24"]
availability_zones    = ["us-east-1a", "us-east-1b"]

# ECS & Container Configuration
ecs_cluster_name      = "sara-cluster"
container_port_app   = 3000
container_port_api   = 8000
container_port_rag   = 8001
app_cpu              = 256
app_memory           = 512
app_desired_count    = 1

# RDS PostgreSQL Configuration
rds_engine_version    = "15.4"
rds_instance_class    = "db.t3.micro"
rds_allocated_storage = 20
rds_database_name     = "sara_db"
rds_username          = "sara_admin"
rds_backup_retention_days = 7

# Neo4j Configuration
neo4j_cpu   = 512
neo4j_memory = 1024
neo4j_port   = 7687

# EFS Configuration
efs_performance_mode = "generalPurpose"
efs_throughput_mode  = "bursting"

# ECR Configuration
ecr_image_tag_mutability = "MUTABLE"

# Common Tags for All Resources
tags = {
  Project     = "sara"
  Environment = "dev"
  ManagedBy   = "Terraform"
}
