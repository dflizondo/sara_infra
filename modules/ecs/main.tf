resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = 7

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-ecs-logs"
    }
  )
}

resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster-${var.environment}"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-cluster-${var.environment}"
    }
  )
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name = aws_ecs_cluster.main.name

  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    base              = 1
    weight            = 100
    capacity_provider = "FARGATE"
  }
}

# ==================== sara_app ====================

resource "aws_ecs_task_definition" "sara_app" {
  family                   = "${var.project_name}-app"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.app_cpu
  memory                   = var.app_memory
  execution_role_arn       = var.ecs_task_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  container_definitions = jsonencode([
    {
      name      = "${var.project_name}-app"
      image     = "${var.sara_app_repository_url}:latest"
      essential = true
      portMappings = [
        {
          containerPort = var.container_port_app
          protocol      = "tcp"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "app"
        }
      }
      environment = [
        {
          name  = "ENVIRONMENT"
          value = var.environment
        },
        {
          name  = "API_URL"
          value = "http://${var.alb_dns_name}/api"
        }
      ]
    }
  ])

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-app-task-def"
    }
  )
}

resource "aws_ecs_service" "sara_app" {
  name            = "${var.project_name}-app-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.sara_app.arn
  desired_count   = var.app_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.ecs_tasks_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.sara_app_target_group_arn
    container_name   = "${var.project_name}-app"
    container_port   = var.container_port_app
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-app-service"
    }
  )
}

# ==================== sara_api ====================

resource "aws_ecs_task_definition" "sara_api" {
  family                   = "${var.project_name}-api"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.app_cpu
  memory                   = var.app_memory
  execution_role_arn       = var.ecs_task_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  container_definitions = jsonencode([
    {
      name      = "${var.project_name}-api"
      image     = "${var.sara_api_repository_url}:latest"
      essential = true
      portMappings = [
        {
          containerPort = var.container_port_api
          protocol      = "tcp"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "api"
        }
      }
      environment = [
        {
          name  = "ENVIRONMENT"
          value = var.environment
        },
        {
          name  = "DB_HOST"
          value = var.rds_address
        },
        {
          name  = "DB_PORT"
          value = "5432"
        },
        {
          name  = "DB_NAME"
          value = var.rds_database_name
        },
        {
          name  = "DB_USER"
          value = var.rds_username
        },
        {
          name  = "RAG_SERVICE_URL"
          value = "http://${var.alb_dns_name}/rag"
        }
      ]
      secrets = [
        {
          name      = "DB_PASSWORD"
          valueFrom = "${var.rds_password_secret_arn}:password::"
        }
      ]
    }
  ])

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-api-task-def"
    }
  )
}

resource "aws_ecs_service" "sara_api" {
  name                   = "${var.project_name}-api-service"
  cluster                = aws_ecs_cluster.main.id
  task_definition        = aws_ecs_task_definition.sara_api.arn
  desired_count          = var.app_desired_count
  launch_type            = "FARGATE"
  enable_execute_command = true

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.ecs_tasks_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.sara_api_target_group_arn
    container_name   = "${var.project_name}-api"
    container_port   = var.container_port_api
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-api-service"
    }
  )
}

# ==================== sara_rag ====================

resource "aws_ecs_task_definition" "sara_rag" {
  family                   = "${var.project_name}-rag"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.neo4j_cpu
  memory                   = var.neo4j_memory
  execution_role_arn       = var.ecs_task_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  container_definitions = jsonencode([
    {
      name      = "${var.project_name}-rag"
      image     = "${var.sara_rag_repository_url}:latest"
      essential = true
      portMappings = [
        {
          containerPort = var.container_port_rag
          protocol      = "tcp"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "rag"
        }
      }
      environment = [
        {
          name  = "ENVIRONMENT"
          value = var.environment
        },
        {
          name  = "DB_HOST"
          value = var.rds_address
        },
        {
          name  = "DB_PORT"
          value = "5432"
        },
        {
          name  = "DB_NAME"
          value = var.rds_database_name
        },
        {
          name  = "DB_USER"
          value = var.rds_username
        },
        {
          name  = "NEO4J_URL"
          value = "bolt://sara-neo4j-service:${var.neo4j_port}"
        },
        {
          name  = "DOCS_PATH"
          value = var.rag_docs_path
        }
      ]
      secrets = [
        {
          name      = "DB_PASSWORD"
          valueFrom = "${var.rds_password_secret_arn}:password::"
        }
      ]
    }
  ])

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-rag-task-def"
    }
  )
}

resource "aws_ecs_service" "sara_rag" {
  name            = "${var.project_name}-rag-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.sara_rag.arn
  desired_count   = var.app_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.ecs_tasks_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.sara_rag_target_group_arn
    container_name   = "${var.project_name}-rag"
    container_port   = var.container_port_rag
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-rag-service"
    }
  )
}

# ==================== Neo4j Service ====================

resource "random_password" "neo4j_password" {
  length  = 32
  special = true
}

resource "aws_secretsmanager_secret" "neo4j_password" {
  name                    = "${var.project_name}/neo4j/password"
  recovery_window_in_days = 7

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-password"
    }
  )
}

resource "aws_secretsmanager_secret_version" "neo4j_password" {
  secret_id = aws_secretsmanager_secret.neo4j_password.id
  secret_string = jsonencode({
    username = "neo4j"
    password = random_password.neo4j_password.result
  })
}

resource "aws_ecs_task_definition" "neo4j" {
  family                   = "${var.project_name}-neo4j"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.neo4j_cpu
  memory                   = var.neo4j_memory
  execution_role_arn       = var.ecs_task_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  volume {
    name = "neo4j-data"
    efs_volume_configuration {
      file_system_id     = var.efs_file_system_id
      transit_encryption = "ENABLED"
      authorization_config {
        access_point_id = var.neo4j_data_access_point_id
      }
    }
  }

  volume {
    name = "neo4j-logs"
    efs_volume_configuration {
      file_system_id     = var.efs_file_system_id
      transit_encryption = "ENABLED"
      authorization_config {
        access_point_id = var.neo4j_logs_access_point_id
      }
    }
  }

  container_definitions = jsonencode([
    {
      name      = "${var.project_name}-neo4j"
      image     = "neo4j:latest"
      essential = true
      portMappings = [
        {
          containerPort = var.neo4j_port
          protocol      = "tcp"
        },
        {
          containerPort = 7474
          protocol      = "tcp"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "neo4j"
        }
      }
      mountPoints = [
        {
          sourceVolume  = "neo4j-data"
          containerPath = "/data"
          readOnly      = false
        },
        {
          sourceVolume  = "neo4j-logs"
          containerPath = "/logs"
          readOnly      = false
        }
      ]
      environment = [
        {
          name  = "NEO4J_ACCEPT_LICENSE_AGREEMENT"
          value = "yes"
        },
        {
          name  = "NEO4J_AUTH"
          value = "neo4j/${random_password.neo4j_password.result}"
        }
      ]
    }
  ])

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-task-def"
    }
  )
}

resource "aws_ecs_service" "neo4j" {
  name            = "${var.project_name}-neo4j-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.neo4j.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.neo4j_security_group_id]
    assign_public_ip = false
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-service"
    }
  )
}
