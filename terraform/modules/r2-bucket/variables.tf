variable "account_id" {
  description = "Cloudflare account that owns the bucket"
  type        = string
}

variable "name" {
  description = "Name of the bucket"
  type        = string
}

variable "delete_after_days" {
  description = "Files older than this are deleted"
  type        = number
}
