# CodeBuild Configuration
resource "aws_codebuild_project" "codebuild_project" {
  name           = var.codebuild_project_name
  description    = var.codebuild_project_description
  build_timeout  = var.build_timeout
  service_role   = var.role
  encryption_key = var.encryption_key != "" ? var.encryption_key : null

  artifacts {
    type = var.artifacts_type
  }

  dynamic "cache" {
    for_each = var.cache_bucket_name != "" ? [1] : []
    content {
      type     = "S3"
      location = "${var.cache_bucket_name}/cache/${var.codebuild_project_name}"
    }
  }

  environment {
    compute_type                = var.compute_type
    image                       = var.env_image
    type                        = var.env_type
    image_pull_credentials_type = var.image_pull_credentials_type
    privileged_mode             = var.privileged_mode

    dynamic "environment_variable" {
      for_each = var.environment_variables
      content {
        name  = environment_variable.value.name
        value = environment_variable.value.value
      }
    }
  }

  logs_config {
    cloudwatch_logs {
      group_name  = var.cloudwatch_group_name
      stream_name = var.cloudwatch_stream_name
    }
    dynamic "s3_logs" {
      for_each = var.cache_bucket_name != "" ? [1] : []
      content {
        status   = "ENABLED"
        location = "${var.cache_bucket_name}/build-log/${var.codebuild_project_name}"
      }
    }
  }

  source {
    type            = var.source_type
    location        = var.source_type != "CODEPIPELINE" && var.source_location != "" ? var.source_location : null
    git_clone_depth = var.source_type != "CODEPIPELINE" ? var.source_git_clone_depth : null
    buildspec       = var.buildspec != "" ? var.buildspec : null

    dynamic "git_submodules_config" {
      for_each = var.source_type != "CODEPIPELINE" && var.fetch_submodules ? [1] : []
      content {
        fetch_submodules = var.fetch_submodules
      }
    }
  }

  source_version = var.source_type != "CODEPIPELINE" && var.source_version != "" ? var.source_version : null

  tags = merge(
    {
      Name = var.codebuild_project_name
    },
    var.tags
  )
}
