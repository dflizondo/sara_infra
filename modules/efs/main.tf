resource "aws_efs_file_system" "neo4j" {
  creation_token   = "${var.project_name}-neo4j-efs-${var.environment}"
  performance_mode = var.efs_performance_mode
  throughput_mode  = var.efs_throughput_mode
  encrypted        = true

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-efs-${var.environment}"
    }
  )
}

resource "aws_efs_access_point" "neo4j_data" {
  file_system_id = aws_efs_file_system.neo4j.id
  root_directory {
    path = "/neo4j/data"
    creation_info {
      owner_gid   = 7474
      owner_uid   = 7474
      permissions = "755"
    }
  }

  posix_user {
    gid = 7474
    uid = 7474
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-data-ap-${var.environment}"
    }
  )
}

resource "aws_efs_access_point" "neo4j_logs" {
  file_system_id = aws_efs_file_system.neo4j.id
  root_directory {
    path = "/neo4j/logs"
    creation_info {
      owner_gid   = 7474
      owner_uid   = 7474
      permissions = "755"
    }
  }

  posix_user {
    gid = 7474
    uid = 7474
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-logs-ap-${var.environment}"
    }
  )
}

resource "aws_efs_mount_target" "neo4j" {
  count           = length(var.private_subnet_ids)
  file_system_id  = aws_efs_file_system.neo4j.id
  subnet_id       = var.private_subnet_ids[count.index]
  security_groups = [var.efs_security_group_id]

  depends_on = []
}
