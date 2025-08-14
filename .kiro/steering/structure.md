# Project Structure & Conventions

## File Organization

### Core Configuration Files
- `provider.tf` - Provider configurations (AWS, Cloudflare, GitHub)
- `versions.tf` - Terraform and provider version constraints
- `backend.tf` - S3 backend configuration
- `variable.tf` - Input variable declarations
- `local.tf` - Local value definitions
- `data.tf` - Data source definitions

### Resource Files by Service
Resources are organized by AWS service or functional area:

- `vpc*.tf` - VPC, subnets, routing, security groups
- `eks*.tf` - EKS clusters and node groups
- `iam_*.tf` - IAM roles, policies, users (organized by purpose)
- `rds*.tf` - Database configurations
- `s3*.tf` - S3 buckets and policies
- `lambda*.tf` - Lambda functions
- `codepipeline*.tf` - CI/CD pipeline configurations
- `cloudwatch*.tf` - Monitoring and logging
- `autoscaling*.tf` - Auto Scaling Groups

### Regional Variants
Files with regional suffixes indicate multi-region resources:
- `*_[region].tf` - Region-specific resources (e.g., `*_tpe.tf` for Tokyo/Taipei)
- `*_local.tf` - Environment-specific local configurations

## Naming Conventions

### Resources
- Use descriptive names: `aws_vpc.vpc`, `aws_security_group.internal_sg`
- Regional resources: `aws_vpc.[region]_vpc`, `aws_security_group.[region]_internal_sg`
- Service-specific prefixes: `[service]_cluster`, `bastion_asg`

### Local Values
- Environment-based: `local.env_type`, `local.env_name`
- Service-specific: `local.eks_cluster_name`, `local.vpc_cidr`
- Regional flags: `local.[region]_enabled`, `local.[service]_enabled`

### Variables
- `env_vars` - Environment configuration object
- `secrets` - Sensitive values (marked sensitive = true)
- `github_org` - Organization name with default

## Architecture Patterns

### Conditional Resources
Use count with local boolean flags:
```hcl
count = local.eks_enabled ? 1 : 0
count = local.[region]_count
```

### Multi-Region Support
- Primary region via default AWS provider
- Additional regions via provider aliases (e.g., `aws.tokyo`)
- Regional resources controlled by `local.[region]_enabled` flags

### Environment Configuration
- Environment-specific values in `local.env_type`
- Nested maps for region/environment combinations
- Production vs non-production logic

### Security Groups
- `external_sg` - Internet-facing resources
- `internal_sg` - VPC-internal communication
- Service-specific security groups as needed

## Module Usage
- External modules from Terraform Registry
- EKS module: `terraform-aws-modules/eks/aws`
- Version pinning for stability