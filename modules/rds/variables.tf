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

variable "rds_security_group_id" {
  type = string
}

variable "rds_engine_version" {
  type = string
}

variable "rds_instance_class" {
  type = string
}

variable "rds_allocated_storage" {
  type = number
}

variable "rds_database_name" {
  type = string
}

variable "rds_username" {
  type = string
}

variable "rds_backup_retention_days" {
  type = number
}

variable "tags" {
  type = map(string)
}
