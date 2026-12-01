output "sara_app_repository_url" {
  description = "sara_app ECR repository URL"
  value       = aws_ecr_repository.sara_app.repository_url
}

output "sara_api_repository_url" {
  description = "sara_api ECR repository URL"
  value       = aws_ecr_repository.sara_api.repository_url
}

output "sara_rag_repository_url" {
  description = "sara_rag ECR repository URL"
  value       = aws_ecr_repository.sara_rag.repository_url
}
