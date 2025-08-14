provider "aws" {
  region = var.primary_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = local.env_type
      ManagedBy   = "terraform"
    }
  }
}

provider "aws" {
  alias  = "taipei"
  region = "ap-east-2"

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = local.env_type
      ManagedBy   = "terraform"
      Region      = "taipei"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

provider "github" {
  token = var.github_token
  owner = var.github_org
}