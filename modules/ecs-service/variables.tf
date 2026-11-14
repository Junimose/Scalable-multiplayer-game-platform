variable "project_name" { type = string }
variable "env" { type = string }
variable "service_name" { type = string } # auth, wallet, transaction
variable "cluster_name" { type = string }
variable "vpc_id" { type = string }
variable "private_subnets" { type = list(string) }
variable "alb_listener_arn" { type = string }
variable "ecr_repo_url" { type = string }
variable "container_port" { type = number }
variable "desired_count" { type = number default = 1 }
variable "region" { type = string default = "us-east-1" }
