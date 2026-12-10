variable "cache_bucket_name" {
  description = "Name of the S3 bucket for caching and build logs"
  type        = string
  default     = ""
}

variable "role" {
  description = "IAM role ARN for CodeBuild"
  type        = string
}

variable "encryption_key" {
  description = "Optional KMS key ARN for encrypting build artifacts"
  type        = string
  default     = ""
}

variable "force_destroy_cache_bucket" {
  description = "Force destroy the S3 bucket"
  type        = bool
  default     = true
}

variable "codebuild_project_name" {
  description = "Name of the CodeBuild project"
  type        = string
}

variable "codebuild_project_description" {
  description = "Description of the CodeBuild project"
  type        = string
  default     = ""
}

variable "build_timeout" {
  description = "Build timeout in minutes"
  type        = number
  default     = 60
}

variable "artifacts_type" {
  description = "Artifacts output type (CODEPIPELINE, NO_ARTIFACTS, S3)"
  type        = string
  default     = "CODEPIPELINE"
}

variable "compute_type" {
  description = "Compute resources for the build environment"
  type        = string
  default     = "BUILD_GENERAL1_SMALL"
}

variable "env_image" {
  description = "Docker image for build environment"
  type        = string
  default     = "aws/codebuild/amazonlinux2-x86_64-standard:5.0"
}

variable "env_type" {
  description = "Type of build environment"
  type        = string
  default     = "LINUX_CONTAINER"
}

variable "image_pull_credentials_type" {
  description = "Credentials type for pulling build image"
  type        = string
  default     = "CODEBUILD"
}

variable "privileged_mode" {
  description = "Whether Docker daemon privileged mode is enabled"
  type        = bool
  default     = false
}

variable "environment_variables" {
  description = "Environment variables for the CodeBuild project"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "fetch_submodules" {
  description = "Whether to fetch git submodules"
  type        = bool
  default     = false
}

variable "source_version" {
  description = "Git branch/tag/commit when not using CODEPIPELINE source"
  type        = string
  default     = ""
}

variable "source_type" {
  description = "Source repository type (CODEPIPELINE, GITHUB, S3, etc.)"
  type        = string
  default     = "CODEPIPELINE"
}

variable "source_location" {
  description = "Source location when not using CODEPIPELINE source"
  type        = string
  default     = ""
}

variable "source_git_clone_depth" {
  description = "Git clone depth when not using CODEPIPELINE source"
  type        = number
  default     = 1
}

variable "buildspec" {
  description = "Inline buildspec YAML or relative buildspec path"
  type        = string
  default     = ""
}

variable "cloudwatch_group_name" {
  description = "CloudWatch Logs group name"
  type        = string
  default     = ""
}

variable "cloudwatch_stream_name" {
  description = "CloudWatch Logs stream name"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags for the CodeBuild project"
  type        = map(string)
  default     = {}
}
