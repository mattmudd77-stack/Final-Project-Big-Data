# Written only: no Google Cloud infrastructure has been deployed.
terraform {
  required_version = ">= 1.6"
  required_providers {
    google = { source = "hashicorp/google", version = "~> 7.0" }
  }
}
variable "project_id" { type = string }
variable "region" {
  type    = string
  default = "us-central1"
}
variable "image_uri" {
  type        = string
  description = "Existing accessible Artifact Registry container image URI."
}
variable "game_secret" {
  type      = string
  sensitive = true
}
provider "google" {
  project = var.project_id
  region  = var.region
}
resource "google_project_service" "run" {
  service            = "run.googleapis.com"
  disable_on_destroy = false
}
resource "google_cloud_run_v2_service" "game" {
  name                = "musillion"
  location            = var.region
  deletion_protection = false
  ingress             = "INGRESS_TRAFFIC_ALL"
  template {
    scaling {
      min_instance_count = 0
      max_instance_count = 2
    }
    containers {
      image = var.image_uri
      ports { container_port = 3000 }
      env {
        name  = "GAME_SECRET"
        value = var.game_secret
      }
      resources {
        limits = { cpu = "1", memory = "512Mi" }
      }
    }
  }
  depends_on = [google_project_service.run]
}
resource "google_cloud_run_v2_service_iam_member" "public" {
  location = google_cloud_run_v2_service.game.location
  name     = google_cloud_run_v2_service.game.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
output "url" { value = google_cloud_run_v2_service.game.uri }
