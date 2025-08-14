output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.vpc.id
}

output "vpc_cidr_block" {
  description = "VPC CIDR block"
  value       = aws_vpc.vpc.cidr_block
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "eks_cluster_endpoint" {
  description = "EKS cluster endpoint"
  value       = local.eks_enabled ? module.eks[0].cluster_endpoint : null
}

output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = local.eks_enabled ? module.eks[0].cluster_name : null
}

output "eks_cluster_security_group_id" {
  description = "EKS cluster security group ID"
  value       = local.eks_enabled ? module.eks[0].cluster_security_group_id : null
}

output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = local.rds_enabled ? aws_db_instance.default[0].endpoint : null
  sensitive   = true
}

output "s3_bucket_name" {
  description = "S3 bucket name"
  value       = local.s3_enabled ? aws_s3_bucket.app_data[0].bucket : null
}

output "cloudwatch_log_group_name" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.application.name
}