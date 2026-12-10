output "codepipeline_frontend_arn" {
  description = "ARN of the frontend CodePipeline"
  value       = module.carshub_frontend_codepipeline.arn
}

output "codepipeline_backend_arn" {
  description = "ARN of the backend CodePipeline"
  value       = module.carshub_backend_codepipeline.arn
}

output "codestar_connection_arn" {
  description = "ARN of the GitHub CodeStar connection (must be authorized in AWS Console if status is PENDING)"
  value       = aws_codestarconnections_connection.carshub_codepipeline_codestar_connection.arn
}

output "codedeploy_frontend_app_name" {
  description = "CodeDeploy ECS application name for frontend"
  value       = module.carshub_codedeploy_frontend.app_name
}

output "codedeploy_backend_app_name" {
  description = "CodeDeploy ECS application name for backend"
  value       = module.carshub_codedeploy_backend.app_name
}

output "security_reports_bucket" {
  description = "S3 bucket storing SAST, SCA, and Trivy image scan reports"
  value       = module.carshub_security_reports_bucket.bucket
}

output "pipeline_kms_key_arn" {
  description = "KMS key ARN used to encrypt pipeline artifacts and security reports"
  value       = aws_kms_key.pipeline_key.arn
}
