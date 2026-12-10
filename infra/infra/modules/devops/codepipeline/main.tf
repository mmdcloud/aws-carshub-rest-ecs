# CodePipeline Configuration
resource "aws_codepipeline" "carshub_pipeline" {
  name           = var.name
  role_arn       = var.role_arn
  pipeline_type  = var.pipeline_type
  execution_mode = var.pipeline_type == "V2" ? var.execution_mode : null

  artifact_store {
    location = var.artifact_bucket
    type     = var.artifact_store_type

    dynamic "encryption_key" {
      for_each = var.encryption_key_id != "" ? [1] : []
      content {
        id   = var.encryption_key_id
        type = "KMS"
      }
    }
  }

  dynamic "stage" {
    for_each = var.stages
    content {
      name = stage.value.name
      dynamic "action" {
        for_each = stage.value.actions
        content {
          name             = action.value.name
          category         = action.value.category
          owner            = action.value.owner
          provider         = action.value.provider
          version          = action.value.version
          run_order        = action.value.run_order
          input_artifacts  = action.value.input_artifacts
          output_artifacts = action.value.output_artifacts

          configuration = {
            for k, v in action.value.configuration : k => v
          }
        }
      }
    }
  }

  tags = var.tags
}
