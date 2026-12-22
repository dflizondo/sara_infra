# AWS & Environment
variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "sara"
}

# VPC & Networking
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (ALB)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (ECS, RDS, Neo4j)"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "availability_zones" {
  description = "Availability zones for subnets"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

# ECS Configuration
variable "ecs_cluster_name" {
  description = "ECS Cluster name"
  type        = string
  default     = "sara-cluster"
}

variable "container_port_app" {
  description = "Port for sara_app container (nginx)"
  type        = number
  default     = 80
}

variable "container_port_api" {
  description = "Port for sara_api container (nginx)"
  type        = number
  default     = 80
}

variable "container_port_rag" {
  description = "Port for sara_rag container"
  type        = number
  default     = 8000
}

variable "app_cpu" {
  description = "CPU units for ECS task (256 = 0.25 vCPU)"
  type        = number
  default     = 256
}

variable "app_memory" {
  description = "Memory (MB) for ECS task"
  type        = number
  default     = 512
}

variable "app_desired_count" {
  description = "Desired number of tasks to run"
  type        = number
  default     = 1
}

# RDS PostgreSQL Configuration
variable "rds_engine_version" {
  description = "PostgreSQL version (supports pgvector in 17+)"
  type        = string
  default     = "17.12"
}

variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "rds_allocated_storage" {
  description = "Allocated storage for RDS in GB"
  type        = number
  default     = 20
}

variable "rds_database_name" {
  description = "RDS initial database name"
  type        = string
  default     = "sara_db"
}

variable "rds_username" {
  description = "RDS master username"
  type        = string
  default     = "sara_admin"
}

variable "rds_backup_retention_days" {
  description = "RDS backup retention period in days"
  type        = number
  default     = 7
}

# Neo4j Configuration
variable "neo4j_memory" {
  description = "Memory (MB) for Neo4j ECS task"
  type        = number
  default     = 1024
}

variable "neo4j_cpu" {
  description = "CPU units for Neo4j ECS task"
  type        = number
  default     = 512
}

variable "neo4j_port" {
  description = "Neo4j Bolt protocol port"
  type        = number
  default     = 7687
}

# EFS Configuration (for Neo4j persistence)
variable "efs_performance_mode" {
  description = "EFS performance mode (generalPurpose or maxIO)"
  type        = string
  default     = "generalPurpose"
}

variable "efs_throughput_mode" {
  description = "EFS throughput mode (bursting or provisioned)"
  type        = string
  default     = "bursting"
}

# ECR Configuration
variable "ecr_repository_names" {
  description = "ECR repository names for container images"
  type        = list(string)
  default     = ["sara-app", "sara-api", "sara-rag"]
}

variable "ecr_image_tag_mutability" {
  description = "ECR image tag mutability (MUTABLE or IMMUTABLE)"
  type        = string
  default     = "MUTABLE"
}

# Common Tags
variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Project   = "sara"
    ManagedBy = "Terraform"
    CreatedAt = "2024"
  }
}

variable "rag_docs_path" {
  description = "Path to the RAG documents inside the container"
  type        = string
  default     = "/app/conocimiento_sara"
}
