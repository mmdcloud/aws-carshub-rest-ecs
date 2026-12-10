variable "region" {
  description = "The AWS region to deploy CI/CD resources in"
  type        = string
  default     = "us-east-1"
}

variable "github_repository" {
  description = "GitHub repository in owner/repo format"
  type        = string
  default     = "mmdcloud/carshub-rest-ecs"
}

variable "github_branch" {
  description = "GitHub branch that triggers the frontend and backend pipelines"
  type        = string
  default     = "master"
}

variable "frontend_app_dir" {
  description = "Relative path to the frontend application inside the repository"
  type        = string
  default     = "src/frontend"
}

variable "backend_app_dir" {
  description = "Relative path to the backend application inside the repository"
  type        = string
  default     = "src/backend/api"
}

variable "cdn_url" {
  description = "CDN hostname (without protocol) baked into the frontend Next.js build"
  type        = string
  default     = "picsum.photos"
}

variable "notification_email" {
  description = "Email address subscribed to pipeline approval, failure, and security SNS topics"
  type        = string
  default     = "madmaxcloudonline@gmail.com"
}

variable "staging_deployment_config_name" {
  description = "CodeDeploy ECS deployment configuration for Staging"
  type        = string
  default     = "CodeDeployDefault.ECSAllAtOnce"
}

variable "prod_deployment_config_name" {
  description = "CodeDeploy ECS deployment configuration for Production (canary/linear traffic shift)"
  type        = string
  default     = "CodeDeployDefault.ECSLinear10PercentEvery1Minutes"
}

variable "prod_frontend_listener_port" {
  description = "Listener port on the production frontend ALB used for CodeDeploy traffic routing (80 or 443)"
  type        = number
  default     = 80
}

variable "enable_rollback_alarms" {
  description = "Enable CloudWatch ALB 5XX alarms to automatically trigger CodeDeploy Blue/Green rollback"
  type        = bool
  default     = true
}
