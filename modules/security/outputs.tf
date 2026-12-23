output "alb_security_group_id" {
  description = "ALB security group ID"
  value       = aws_security_group.alb.id
}

output "ecs_tasks_security_group_id" {
  description = "ECS tasks security group ID"
  value       = aws_security_group.ecs_tasks.id
}

output "rds_security_group_id" {
  description = "RDS security group ID"
  value       = aws_security_group.rds.id
}

output "neo4j_security_group_id" {
  description = "Neo4j security group ID"
  value       = aws_security_group.neo4j.id
}

output "neo4j_alb_security_group_id" {
  description = "Internal ALB security group ID for Neo4j HTTP"
  value       = aws_security_group.neo4j_alb.id
}

output "efs_security_group_id" {
  description = "EFS security group ID"
  value       = aws_security_group.efs.id
}
