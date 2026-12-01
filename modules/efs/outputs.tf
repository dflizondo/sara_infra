output "efs_file_system_id" {
  description = "EFS file system ID"
  value       = aws_efs_file_system.neo4j.id
}

output "efs_mount_target_ids" {
  description = "EFS mount target IDs"
  value       = aws_efs_mount_target.neo4j[*].id
}

output "neo4j_data_access_point_id" {
  description = "Neo4j data access point ID"
  value       = aws_efs_access_point.neo4j_data.id
}

output "neo4j_logs_access_point_id" {
  description = "Neo4j logs access point ID"
  value       = aws_efs_access_point.neo4j_logs.id
}
