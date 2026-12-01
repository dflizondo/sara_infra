output "alb_id" {
  description = "ALB ID"
  value       = aws_lb.main.id
}

output "alb_arn" {
  description = "ALB ARN"
  value       = aws_lb.main.arn
}

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = aws_lb.main.dns_name
}

output "sara_app_target_group_arn" {
  description = "sara_app target group ARN"
  value       = aws_lb_target_group.sara_app.arn
}

output "sara_api_target_group_arn" {
  description = "sara_api target group ARN"
  value       = aws_lb_target_group.sara_api.arn
}

output "sara_rag_target_group_arn" {
  description = "sara_rag target group ARN"
  value       = aws_lb_target_group.sara_rag.arn
}
