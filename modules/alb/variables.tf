variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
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

variable "tags" {
  type = map(string)
}
