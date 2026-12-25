terraform {
  required_version = ">= 1.5.0"

  backend "gcs" {
    bucket = "flash-gasket-486800-p9-tfstate"
    prefix = "serverless-api/prod"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}