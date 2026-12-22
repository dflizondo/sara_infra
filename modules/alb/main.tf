resource "aws_lb" "main" {
  name               = "${var.project_name}-alb-${var.environment}"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_security_group_id]
  subnets            = var.public_subnet_ids

  enable_deletion_protection = var.environment == "prod" ? true : false

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-alb-${var.environment}"
    }
  )
}

resource "aws_lb_target_group" "sara_app" {
  name        = "${var.project_name}-app-tg-${var.environment}-v2"
  port        = var.container_port_app
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 30
    path                = "/"
    matcher             = "200"
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-app-tg-${var.environment}-v2"
    }
  )
}

resource "aws_lb_target_group" "sara_api" {
  name        = "${var.project_name}-api-tg-${var.environment}"
  port        = var.container_port_api
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 30
    # /up lo sirve Laravel (pasa por nginx -> PHP-FPM -> app), a diferencia de
    # /health que nginx responde solo. El health check va directo al target,
    # por lo que no depende de la regla /api/* del listener.
    path                = "/up"
    matcher             = "200"
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-api-tg-${var.environment}"
    }
  )
}

resource "aws_lb_target_group" "sara_rag" {
  name        = "${var.project_name}-rag-tg-${var.environment}-v2"
  port        = var.container_port_rag
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 30
    path                = "/health"
    matcher             = "200"
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-rag-tg-${var.environment}-v2"
    }
  )
}

resource "aws_lb_listener" "main" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.sara_app.arn
  }
}

resource "aws_lb_listener_rule" "sara_api" {
  listener_arn = aws_lb_listener.main.arn
  # Debe evaluarse DESPUÉS de sara_rag, cuyos paths /api/ask* son más específicos que /api/*
  priority     = 10

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.sara_api.arn
  }

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }
}

resource "aws_lb_listener_rule" "sara_rag" {
  listener_arn = aws_lb_listener.main.arn
  priority     = 2

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.sara_rag.arn
  }

  condition {
    path_pattern {
      # sara_api llama a rag vía ALB (PYTHON_RAG_BASE_URL = http://<alb>) con
      # /api/ask, /api/ask-stream y /api/conversations/*; FastAPI no usa prefijo /rag.
      values = ["/rag/*", "/api/ask", "/api/ask-stream", "/api/conversations/*"]
    }
  }
}
