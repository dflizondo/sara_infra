output "rds_endpoint" {
  description = "RDS endpoint (address:port)"
  value       = aws_db_instance.postgres.endpoint
  sensitive   = true
}

output "rds_address" {
  description = "RDS address"
  value       = aws_db_instance.postgres.address
}

output "rds_port" {
  description = "RDS port"
  value       = aws_db_instance.postgres.port
}

output "rds_database_name" {
  description = "RDS database name"
  value       = aws_db_instance.postgres.db_name
}

output "rds_username" {
  description = "RDS master username"
  value       = aws_db_instance.postgres.username
}

output "rds_password_secret_arn" {
  description = "ARN of RDS password secret"
  value       = aws_secretsmanager_secret.rds_password.arn
}

output "rds_connection_string_parameter" {
  description = "SSM Parameter name for connection string"
  value       = aws_ssm_parameter.rds_connection_string.name
}
