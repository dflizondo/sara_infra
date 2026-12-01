resource "aws_db_parameter_group" "postgres" {
  name        = "${var.project_name}-postgres-params-${var.environment}"
  family      = "postgres15"
  description = "Parameter group for PostgreSQL with pgvector support"

  parameter {
    name  = "shared_preload_libraries"
    value = "vector"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-postgres-params-${var.environment}"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_db_subnet_group" "postgres" {
  name       = "${var.project_name}-postgres-subnet-group-${var.environment}"
  subnet_ids = var.private_subnet_ids

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-postgres-subnet-group-${var.environment}"
    }
  )
}

resource "random_password" "rds_password" {
  length  = 32
  special = true
}

resource "aws_db_instance" "postgres" {
  identifier             = "${var.project_name}-postgres-${var.environment}"
  engine                 = "postgres"
  engine_version         = var.rds_engine_version
  instance_class         = var.rds_instance_class
  allocated_storage      = var.rds_allocated_storage
  db_name                = var.rds_database_name
  username               = var.rds_username
  password               = random_password.rds_password.result
  parameter_group_name   = aws_db_parameter_group.postgres.name
  db_subnet_group_name   = aws_db_subnet_group.postgres.name
  vpc_security_group_ids = [var.rds_security_group_id]

  multi_az               = var.environment == "prod" ? true : false
  storage_encrypted      = true
  backup_retention_period = var.rds_backup_retention_days
  backup_window          = "03:00-04:00"
  maintenance_window     = "mon:04:00-mon:05:00"
  publicly_accessible    = false

  skip_final_snapshot       = var.environment != "prod" ? true : false
  final_snapshot_identifier = "${var.project_name}-postgres-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-postgres-${var.environment}"
    }
  )
}

resource "aws_secretsmanager_secret" "rds_password" {
  name                    = "${var.project_name}/rds/password"
  recovery_window_in_days = 7

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-rds-password"
    }
  )
}

resource "aws_secretsmanager_secret_version" "rds_password" {
  secret_id = aws_secretsmanager_secret.rds_password.id
  secret_string = jsonencode({
    username = aws_db_instance.postgres.username
    password = aws_db_instance.postgres.password
    engine   = "postgres"
    host     = aws_db_instance.postgres.endpoint
    port     = 5432
    dbname   = aws_db_instance.postgres.db_name
  })
}

resource "aws_ssm_parameter" "rds_connection_string" {
  name  = "/${var.project_name}/rds/connection_string"
  type  = "String"
  value = "postgresql://${aws_db_instance.postgres.username}:${random_password.rds_password.result}@${aws_db_instance.postgres.endpoint}/${aws_db_instance.postgres.db_name}"

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-rds-connection-string"
    }
  )
}
