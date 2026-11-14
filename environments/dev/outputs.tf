output "cluster_name" {
  value = aws_ecs_cluster.main.name
}
output "alb_dns_name" {
  value = aws_lb.main.dns_name
}
output "ecr_urls" {
  value = {
    auth        = aws_ecr_repository.auth.repository_url
    wallet      = aws_ecr_repository.wallet.repository_url
    transaction = aws_ecr_repository.transaction.repository_url
  }
}
output "region" {
  value = var.region
}
