variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "ecs_tasks_security_group_id" {
  type = string
}

variable "neo4j_security_group_id" {
  type = string
}

variable "sara_app_target_group_arn" {
  type = string
}

variable "sara_api_target_group_arn" {
  type = string
}

variable "sara_rag_target_group_arn" {
  type = string
}

variable "ecs_task_execution_role_arn" {
  type = string
}

variable "ecs_task_role_arn" {
  type = string
}

variable "sara_app_repository_url" {
  type = string
}

variable "sara_api_repository_url" {
  type = string
}

variable "sara_rag_repository_url" {
  type = string
}

variable "rds_address" {
  type = string
}

variable "rds_database_name" {
  type = string
}

variable "rds_username" {
  type = string
}

variable "rds_password_secret_arn" {
  type = string
}

variable "efs_file_system_id" {
  type = string
}

variable "neo4j_data_access_point_id" {
  type = string
}

variable "neo4j_logs_access_point_id" {
  type = string
}

variable "alb_dns_name" {
  type = string
}

variable "container_port_app" {
  type = number
}

variable "container_port_api" {
  type = number
}

variable "container_port_rag" {
  type = number
}

variable "neo4j_port" {
  type = number
}

variable "app_cpu" {
  type = number
}

variable "app_memory" {
  type = number
}

variable "app_desired_count" {
  type = number
}

variable "neo4j_cpu" {
  type = number
}

variable "neo4j_memory" {
  type = number
}

variable "neo4j_target_group_arn" {
  description = "Target group of the internal Neo4j ALB"
  type        = string
}

variable "neo4j_alb_dns_name" {
  description = "DNS name of the internal Neo4j ALB"
  type        = string
}

variable "neo4j_http_port" {
  description = "Neo4j HTTP API port (ALB listener and container port)"
  type        = number
}

variable "tags" {
  type = map(string)
}

variable "rag_docs_path" {
  description = "Path to the RAG knowledge documents inside the container"
  type        = string
  default     = "/app/conocimiento_sara"
}
