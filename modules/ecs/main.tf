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
  name                   = "${var.project_name}-app-service"
  cluster                = aws_ecs_cluster.main.id
  task_definition        = aws_ecs_task_definition.sara_app.arn
  desired_count          = var.app_desired_count
  launch_type            = "FARGATE"
  enable_execute_command = true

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

resource "random_id" "sara_api_app_key" {
  byte_length = 32
}

resource "aws_secretsmanager_secret" "sara_api_app_key" {
  name                    = "${var.project_name}/api/app-key"
  recovery_window_in_days = 7

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-api-app-key"
    }
  )
}

resource "aws_secretsmanager_secret_version" "sara_api_app_key" {
  secret_id     = aws_secretsmanager_secret.sara_api_app_key.id
  secret_string = "base64:${random_id.sara_api_app_key.b64_std}"
}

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
          name  = "APP_NAME"
          value = "Laravel"
        },
        {
          name  = "APP_ENV"
          value = var.environment
        },
        {
          name  = "APP_URL"
          value = "http://${var.alb_dns_name}"
        },
        {
          name  = "FRONTEND_URL"
          value = "http://${var.alb_dns_name}"
        },
        {
          name  = "LOG_LEVEL"
          value = "info"
        },
        {
          name  = "DB_CONNECTION"
          value = "pgsql"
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
          name  = "DB_DATABASE"
          value = var.rds_database_name
        },
        {
          name  = "DB_USERNAME"
          value = var.rds_username
        },
        {
          name  = "AWS_DEFAULT_REGION"
          value = var.aws_region
        },
        {
          name  = "PYTHON_RAG_BASE_URL"
          value = "http://${var.alb_dns_name}"
        },
        {
          name  = "PYTHON_RAG_TIMEOUT"
          value = "180"
        }
      ]
      secrets = [
        {
          name      = "APP_KEY"
          valueFrom = aws_secretsmanager_secret.sara_api_app_key.arn
        },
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

resource "aws_secretsmanager_secret" "sara_rag_openrouter_api_key" {
  name                    = "${var.project_name}/rag/openrouter-api-key"
  recovery_window_in_days = 7

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-rag-openrouter-api-key"
    }
  )
}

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
          name  = "DEBUG"
          value = "false"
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
          name  = "POSTGRES_HOST"
          value = var.rds_address
        },
        {
          name  = "POSTGRES_PORT"
          value = "5432"
        },
        {
          name  = "POSTGRES_DB"
          value = var.rds_database_name
        },
        {
          name  = "POSTGRES_USER"
          value = var.rds_username
        },
        {
          name  = "NEO4J_URI"
          value = "http://${var.neo4j_alb_dns_name}:${var.neo4j_http_port}"
        },
        {
          name  = "NEO4J_USER"
          value = "neo4j"
        },
        {
          name  = "LLM_PROVIDER"
          value = "openrouter"
        },
        {
          name  = "LLM_MODEL"
          value = "google/gemini-3.5-flash-lite"
        },
        {
          name  = "OPENROUTER_BASE_URL"
          value = "https://openrouter.ai/api/v1"
        },
        {
          name  = "OPENROUTER_MODEL_FAST"
          value = "google/gemini-3.5-flash-lite"
        },
        {
          name  = "OPENROUTER_MODEL_FAST_FALLBACK"
          value = "deepseek/deepseek-chat-v3-0324"
        },
        {
          name  = "OPENROUTER_MODEL_DEEP"
          value = ""
        },
        {
          name  = "OPENROUTER_MODEL_ROUTING_ENABLED"
          value = "true"
        },
        {
          name  = "OPENROUTER_DEEP_MAX_INPUT_CHARS"
          value = "2048"
        },
        {
          name  = "EMBED_PROVIDER"
          value = "openrouter"
        },
        {
          name  = "OPENROUTER_EMBEDDING_MODEL"
          value = "openai/text-embedding-3-small"
        },
        {
          name  = "COLLECTION_NAME"
          value = "algebra_lineal"
        },
        {
          name  = "RETRIEVAL_TYPE"
          value = "VECTOR"
        },
        {
          name  = "TOP_K"
          value = "4"
        },
        {
          name  = "CHUNK_SIZE"
          value = "300"
        },
        {
          name  = "CHUNK_OVERLAP"
          value = "80"
        },
        {
          name  = "TEMPERATURE"
          value = "0.1"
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
        },
        {
          name      = "POSTGRES_PASSWORD"
          valueFrom = "${var.rds_password_secret_arn}:password::"
        },
        {
          name      = "NEO4J_PASSWORD"
          valueFrom = "${aws_secretsmanager_secret.neo4j_password.arn}:password::"
        },
        {
          name      = "OPENROUTER_API_KEY"
          valueFrom = aws_secretsmanager_secret.sara_rag_openrouter_api_key.arn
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
  name                   = "${var.project_name}-rag-service"
  cluster                = aws_ecs_cluster.main.id
  task_definition        = aws_ecs_task_definition.sara_rag.arn
  desired_count          = var.app_desired_count
  launch_type            = "FARGATE"
  enable_execute_command = true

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

  # Neo4j usa un solo store en EFS: no debe haber dos tareas a la vez.
  # Se detiene la tarea vieja antes de arrancar la nueva.
  # Tiempo para arrancar Neo4j sobre EFS (~40 s) antes de evaluar el health check del ALB.
  health_check_grace_period_seconds = 180

  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.neo4j_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.neo4j_target_group_arn
    container_name   = "${var.project_name}-neo4j"
    container_port   = var.neo4j_http_port
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-service"
    }
  )
}
