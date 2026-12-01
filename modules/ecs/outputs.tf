output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.main.name
}

output "ecs_cluster_arn" {
  description = "ECS cluster ARN"
  value       = aws_ecs_cluster.main.arn
}

output "sara_app_service_name" {
  description = "sara_app ECS service name"
  value       = aws_ecs_service.sara_app.name
}

output "sara_api_service_name" {
  description = "sara_api ECS service name"
  value       = aws_ecs_service.sara_api.name
}

output "sara_rag_service_name" {
  description = "sara_rag ECS service name"
  value       = aws_ecs_service.sara_rag.name
}

output "neo4j_service_name" {
  description = "Neo4j ECS service name"
  value       = aws_ecs_service.neo4j.name
}

output "neo4j_password_secret_arn" {
  description = "ARN of Neo4j password secret"
  value       = aws_secretsmanager_secret.neo4j_password.arn
}
