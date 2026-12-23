# ALB interno para Neo4j (API HTTP en 7474). No es público: solo accesible desde la VPC.

variable "private_subnet_ids" {
  description = "Private subnets where the internal Neo4j ALB lives"
  type        = list(string)
}

variable "neo4j_alb_security_group_id" {
  description = "Security group for the internal Neo4j ALB"
  type        = string
}

variable "neo4j_http_port" {
  description = "Neo4j HTTP API port"
  type        = number
  default     = 7474
}

resource "aws_lb" "neo4j" {
  name               = "${var.project_name}-neo4j-alb-${var.environment}"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [var.neo4j_alb_security_group_id]
  subnets            = var.private_subnet_ids

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-neo4j-alb-${var.environment}"
    }
  )
}

resource "aws_lb_target_group" "neo4j" {
  name        = "${var.project_name}-neo4j-tg-${var.environment}"
  port        = var.neo4j_http_port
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
      Name = "${var.project_name}-neo4j-tg-${var.environment}"
    }
  )
}

resource "aws_lb_listener" "neo4j" {
  load_balancer_arn = aws_lb.neo4j.arn
  port              = var.neo4j_http_port
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.neo4j.arn
  }
}

output "neo4j_alb_dns_name" {
  description = "Internal DNS name of the Neo4j ALB"
  value       = aws_lb.neo4j.dns_name
}

output "neo4j_target_group_arn" {
  description = "Neo4j target group ARN"
  value       = aws_lb_target_group.neo4j.arn
}
