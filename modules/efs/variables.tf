variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "efs_security_group_id" {
  type = string
}

variable "efs_performance_mode" {
  type = string
}

variable "efs_throughput_mode" {
  type = string
}

variable "tags" {
  type = map(string)
}
