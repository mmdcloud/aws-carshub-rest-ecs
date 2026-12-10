variable "name" {
  description = "Name of the CodePipeline"
  type        = string
}

variable "role_arn" {
  description = "IAM role ARN for the CodePipeline"
  type        = string
}

variable "pipeline_type" {
  description = "CodePipeline type (V1 or V2)"
  type        = string
  default     = "V2"
}

variable "execution_mode" {
  description = "CodePipeline V2 execution mode (QUEUED, SUPERSEDED, PARALLEL)"
  type        = string
  default     = "QUEUED"
}

variable "artifact_bucket" {
  description = "S3 bucket for storing artifacts"
  type        = string
}

variable "artifact_store_type" {
  description = "Type of artifact store (e.g., S3)"
  type        = string
  default     = "S3"
}

variable "encryption_key_id" {
  description = "Optional KMS key ARN/ID for artifact store encryption"
  type        = string
  default     = ""
}

variable "stages" {
  description = "Stages of the CodePipeline"
  type = list(object({
    name = string
    actions = list(object({
      name             = string
      category         = string
      owner            = string
      provider         = string
      version          = string
      run_order        = optional(number, 1)
      input_artifacts  = list(string)
      output_artifacts = list(string)
      configuration    = map(string)
    }))
  }))
}

variable "tags" {
  description = "Tags for the CodePipeline"
  type        = map(string)
  default     = {}
}
