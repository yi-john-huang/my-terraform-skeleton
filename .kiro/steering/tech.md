# Technology Stack

## Infrastructure as Code
- **Terraform** >= 1.8.2 - Primary IaC tool
- **AWS Provider** 6.8.0 - Main cloud provider
- **Cloudflare Provider** 5.8.2 - DNS and CDN management
- **GitHub Provider** 6.6.0 - Repository and CI/CD integration

## Cloud Providers & Services
- **AWS** - Primary cloud platform with multi-region support
  - Primary regions + additional regional provider aliases as needed
  - EKS, RDS, S3, EFS, CodePipeline, CodeBuild
  - WAF, CloudWatch, IAM, VPC endpoints
- **Cloudflare** - DNS and web security (optional)
- **GitHub** - Source control and CI/CD integration (optional)

## Container Orchestration
- **Amazon EKS** with configurable node groups:
  - General workloads (SPOT instances for cost optimization)
  - Workflow-specific nodes (ON_DEMAND, tainted for isolation)
  - Compute-intensive workloads (various sizes, tainted)

## Common Commands

### Terraform Operations
```bash
# Format code
terraform fmt

# Initialize and plan
terraform init
terraform plan

# Apply changes
terraform apply

# Validate configuration
terraform validate
```

### Development Workflow
- Use `terraform fmt` for consistent formatting
- Environment-specific configurations via variables
- Secrets managed through sensitive variables

## Build System
- **Node.js** package.json for script management (optional)
- Format checking via `terraform fmt`