# A private bucket in the EU that deletes old files by itself
terraform {
  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
    }
  }
}

resource "cloudflare_r2_bucket" "this" {
  account_id    = var.account_id
  name          = var.name
  jurisdiction  = "eu"
  storage_class = "Standard"

  # OpenTofu must never delete a bucket with data
  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_r2_bucket_lifecycle" "this" {
  account_id   = var.account_id
  bucket_name  = cloudflare_r2_bucket.this.name
  jurisdiction = cloudflare_r2_bucket.this.jurisdiction

  rules = [{
    id         = "delete-old-files"
    enabled    = true
    conditions = { prefix = "" }
    delete_objects_transition = {
      condition = { type = "Age", max_age = var.delete_after_days * 24 * 60 * 60 }
    }
  }]
}
