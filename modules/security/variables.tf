variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "neo4j_port" {
  description = "Neo4j Bolt protocol port"
  type        = number
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
}
