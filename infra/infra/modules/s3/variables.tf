variable "bucket_name" {
  type = string
}
variable "force_destroy" {
  type    = bool
  default = false
}
variable "versioning_enabled" {
  type    = string
  default = "Enabled"
}
variable "kms_key_arn" {
  description = "Optional KMS key ARN for bucket server-side encryption"
  type        = string
  default     = ""
}
variable "objects" {
  type = list(object({
    source = string
    key    = string
  }))
  default = []
}
variable "cors" {
  type = list(object({
    allowed_headers = list(string)
    allowed_methods = list(string)
    allowed_origins = list(string)
    max_age_seconds = number
  }))
  default = []
}
variable "bucket_policy" {
  type    = string
  default = ""
}
variable "bucket_notification" {
  type = object({
    queue = list(object({
      queue_arn = string
      events    = list(string)
    }))
    lambda_function = list(object({
      lambda_function_arn = string
      events              = list(string)
    }))
  })
  default = {
    queue           = []
    lambda_function = []
  }
}
variable "block_public_acls" {
  type    = bool
  default = true
}
variable "block_public_policy" {
  type    = bool
  default = true
}
variable "ignore_public_acls" {
  type    = bool
  default = true
}
variable "restrict_public_buckets" {
  type    = bool
  default = true
}
variable "tags" {
  type    = map(string)
  default = {}
}
