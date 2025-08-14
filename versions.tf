terraform {
  required_version = ">= 1.8.2"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.8.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.8.2"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.6.0"
    }
  }
}