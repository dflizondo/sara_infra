variable "aws_region" {
  description = "Región de AWS donde se desplegará la infraestructura"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Tipo de instancia EC2 (recomendado t3.medium por Neo4j y RAG)"
  type        = string
  default     = "t3.medium"
}

variable "server_name" {
  description = "Nombre taggeado del servidor de producción"
  type        = string
  default     = "sara-production-server"
}

variable "key_pair_name" {
  description = "Nombre del Key Pair ya existente en AWS EC2"
  type        = string
}

variable "data_volume_size_gb" {
  description = "Tamaño en GB del volumen EBS para Postgres y Neo4j"
  type        = number
  default     = 30
}

variable "data_mount_point" {
  description = "Directorio donde se montará el volumen EBS en la instancia"
  type        = string
  default     = "/mnt/sara-data"
}
