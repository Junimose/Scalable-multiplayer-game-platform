terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
provider "aws" {
  region = var.region
}

# --- NEW VPC FOR GAME API ---
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = "${var.project_name}-${var.env}-vpc" }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project_name}-${var.env}-igw" }
}

resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "${var.region}a"
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.project_name}-${var.env}-public-a" }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "${var.region}b"
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.project_name}-${var.env}-public-b" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }
}

resource "aws_route_table_association" "a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table_association" "b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

# --- ECS & ECR ---
resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-${var.env}-cluster"
}

resource "aws_ecr_repository" "auth" {
  name = "${var.project_name}-${var.env}-auth"
}
resource "aws_ecr_repository" "wallet" {
  name = "${var.project_name}-${var.env}-wallet"
}
resource "aws_ecr_repository" "transaction" {
  name = "${var.project_name}-${var.env}-transaction"
}

# --- ALB ---
resource "aws_security_group" "alb" {
  name   = "${var.project_name}-${var.env}-alb-sg"
  vpc_id = aws_vpc.main.id
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_lb" "main" {
  name               = "${var.project_name}-${var.env}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]
}

resource "aws_dynamodb_table" "users" {
  name         = "aurora-game-users"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "userId"
  attribute {
    name = "userId"
    type = "S"
  }
  tags = {
    Name = "aurora-game-users"
  }
}

resource "aws_dynamodb_table" "wallet" {
  name         = "aurora-game-wallet"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "userId"
  attribute {
    name = "userId"
    type = "S"
  }
  tags = {
    Name = "aurora-game-wallet"
  }
}

resource "aws_dynamodb_table" "transactions" {
  name         = "aurora-game-transactions"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "transactionId"
  attribute {
    name = "transactionId"
    type = "S"
  }
  tags = {
    Name = "aurora-game-transactions"
  }
}

resource "aws_ecr_repository" "game" {
  name = "${var.project_name}-${var.env}-game"
}



resource "aws_appautoscaling_target" "game" {
  max_capacity       = 10
  min_capacity       = 1
  resource_id        = "service/game-wallet-cluster/game-wallet-service"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

resource "aws_appautoscaling_policy" "game_cpu" {
  name               = "game-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.game.resource_id
  scalable_dimension = aws_appautoscaling_target.game.scalable_dimension
  service_namespace  = aws_appautoscaling_target.game.service_namespace
  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value       = 70.0
    scale_in_cooldown  = 60
    scale_out_cooldown = 60
  }
}