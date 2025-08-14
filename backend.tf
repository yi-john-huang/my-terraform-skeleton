terraform {
  backend "s3" {
    bucket         = "terraform-state-bucket-example"
    key            = "infrastructure/terraform.tfstate"
    region         = "ap-east-2"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}