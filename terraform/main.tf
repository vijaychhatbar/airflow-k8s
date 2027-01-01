# Everything we have at Cloudflare. Run with: ./scripts/tofu.sh plan

module "airflow_backups" {
  source = "./modules/r2-bucket"

  account_id        = var.account_id
  name              = "airflow-backups"
  delete_after_days = 30
}
