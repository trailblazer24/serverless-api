data "google_project" "current" {}

# 1. Dedicated Service Account for GitHub Actions
resource "google_service_account" "gha_deployer" {
  account_id   = "gha-deployer"
  display_name = "GitHub Actions Keyless Deployer"
}

# 2. Workload Identity Pool
resource "google_iam_workload_identity_pool" "github_pool" {
  workload_identity_pool_id = "github-pool"
  display_name              = "GitHub Actions Pool"
  description               = "OIDC identity pool for GitHub Actions workflows"
}

# 3. GitHub OIDC Provider (locked strictly to your repository)
resource "google_iam_workload_identity_pool_provider" "github_provider" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-provider"
  display_name                       = "GitHub OIDC Provider"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.actor"      = "assertion.actor"
    "attribute.repository" = "assertion.repository"
  }

  attribute_condition = "assertion.repository == '${var.github_repo}'"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# 4. Allow ONLY trailblazer24/serverless-api to impersonate gha-deployer
resource "google_service_account_iam_member" "wif_impersonation" {
  service_account_id = google_service_account.gha_deployer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/projects/${data.google_project.current.number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.github_pool.workload_identity_pool_id}/attribute.repository/${var.github_repo}"
}

# 5. Scoped Project-Level Roles for Terraform & Cloud Run Deployments
locals {
  gha_project_roles = toset([
    "roles/run.admin",                      # Manage Cloud Run service & public invoker IAM
    "roles/artifactregistry.writer",        # Push Docker images to Artifact Registry
    "roles/bigquery.admin",                 # Manage BigQuery dataset & partitioned table
    "roles/pubsub.admin",                   # Manage Pub/Sub topic & subscription
    "roles/iam.serviceAccountUser",         # Attach runtime SA to Cloud Run revisions
    "roles/iam.workloadIdentityPoolViewer", # Refresh WIF state during terraform plan
    "roles/iam.serviceAccountViewer"        # Refresh SA state during terraform plan
  ])
}

resource "google_project_iam_member" "gha_roles" {
  for_each = local.gha_project_roles
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.gha_deployer.email}"
}

# 6. Bucket-Scoped Access to Terraform Remote State
resource "google_storage_bucket_iam_member" "gha_tfstate_access" {
  bucket = var.tfstate_bucket
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.gha_deployer.email}"
}