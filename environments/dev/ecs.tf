# --- CloudWatch Log Groups ---
resource "aws_cloudwatch_log_group" "auth" {
  name              = "/ecs/${var.project_name}-${var.env}-auth"
  retention_in_days = 7
}
resource "aws_cloudwatch_log_group" "wallet" {
  name              = "/ecs/${var.project_name}-${var.env}-wallet"
  retention_in_days = 7
}
resource "aws_cloudwatch_log_group" "game" {
  name              = "/ecs/${var.project_name}-${var.env}-game"
  retention_in_days = 7
}

# --- IAM for ECS ---
resource "aws_iam_role" "ecs_task_execution" {
  name = "${var.project_name}-${var.env}-exec-role"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Action = "sts:AssumeRole", Effect = "Allow", Principal = { Service = "ecs-tasks.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy_attachment" "exec_attach" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "ecs_task_role" {
  name = "${var.project_name}-${var.env}-task-role"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Action = "sts:AssumeRole", Effect = "Allow", Principal = { Service = "ecs-tasks.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy" "dynamo_access" {
  name = "${var.project_name}-${var.env}-dynamo"
  role = aws_iam_role.ecs_task_role.id
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = ["dynamodb:*"], Resource = "*" }]
  })
}

# --- Security Group for ECS tasks ---
resource "aws_security_group" "ecs_tasks" {
  name   = "${var.project_name}-${var.env}-ecs-sg"
  vpc_id = aws_vpc.main.id
  ingress {
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- Target Groups ---
resource "aws_lb_target_group" "auth" {
  name        = "${var.project_name}-${var.env}-auth-tg"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"
  health_check {
    path    = "/"
    matcher = "200-399"
  }
}

resource "aws_lb_target_group" "wallet" {
  name        = "${var.project_name}-${var.env}-wallet-tg"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"
  health_check {
    path    = "/"
    matcher = "200-399"
  }
}

resource "aws_lb_target_group" "game" {
  name        = "${var.project_name}-${var.env}-game-tg"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"
  health_check {
    path    = "/"
    matcher = "200-399"
  }
}

# --- ALB Listener + Rules ---
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.auth.arn
  }
}

resource "aws_lb_listener_rule" "wallet" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 10
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.wallet.arn
  }
  condition {
    path_pattern {
      values = ["/wallet/*", "/wallet"]
    }
  }
}

resource "aws_lb_listener_rule" "game" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 20
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.game.arn
  }
  condition {
    path_pattern {
      values = ["/game/*", "/game"]
    }
  }
}

# --- Task Definitions WITH LOGS ---
resource "aws_ecs_task_definition" "auth" {
  family                   = "${var.project_name}-${var.env}-auth"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn
  container_definitions = jsonencode([{
    name         = "auth"
    image        = "${aws_ecr_repository.auth.repository_url}:latest"
    portMappings = [{ containerPort = 3000 }]
    essential    = true
    environment  = [{ name = "PORT", value = "3000" }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.auth.name
        awslogs-region        = var.region
        awslogs-stream-prefix = "ecs"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "wallet" {
  family                   = "${var.project_name}-${var.env}-wallet"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn
  container_definitions = jsonencode([{
    name         = "wallet"
    image        = "${aws_ecr_repository.wallet.repository_url}:latest"
    portMappings = [{ containerPort = 3000 }]
    essential    = true
    environment  = [{ name = "PORT", value = "3000" }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.wallet.name
        awslogs-region        = var.region
        awslogs-stream-prefix = "ecs"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "game" {
  family                   = "${var.project_name}-${var.env}-game"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn
  container_definitions = jsonencode([{
    name         = "game"
    image        = "${aws_ecr_repository.game.repository_url}:latest"
    portMappings = [{ containerPort = 3000 }]
    essential    = true
    environment  = [{ name = "PORT", value = "3000" }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.game.name
        awslogs-region        = var.region
        awslogs-stream-prefix = "ecs"
      }
    }
  }])
}

# --- ECS Services ---
resource "aws_ecs_service" "auth" {
  name            = "${var.project_name}-${var.env}-auth"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.auth.arn
  desired_count   = 1
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = [aws_subnet.public_a.id, aws_subnet.public_b.id]
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = true
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.auth.arn
    container_name   = "auth"
    container_port   = 3000
  }
}

resource "aws_ecs_service" "wallet" {
  name            = "${var.project_name}-${var.env}-wallet"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.wallet.arn
  desired_count   = 1
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = [aws_subnet.public_a.id, aws_subnet.public_b.id]
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = true
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.wallet.arn
    container_name   = "wallet"
    container_port   = 3000
  }
}

resource "aws_ecs_service" "game" {
  name            = "${var.project_name}-${var.env}-game"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.game.arn
  desired_count   = 4
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = [aws_subnet.public_a.id, aws_subnet.public_b.id]
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = true
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.game.arn
    container_name   = "game"
    container_port   = 3000
  }
}

