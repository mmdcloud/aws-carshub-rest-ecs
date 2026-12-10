data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
}

# -----------------------------------------------------------------------------------------
# Existing Infrastructure Data Sources (Staging & Production)
# -----------------------------------------------------------------------------------------

# ---- Staging ----
data "aws_ecr_repository" "carshub_frontend_ecr_staging_us_east_1" {
  name = "carshub-frontend-staging-${var.region}"
}

data "aws_ecr_repository" "carshub_backend_ecr_staging_us_east_1" {
  name = "carshub-backend-staging-${var.region}"
}

data "aws_ecs_cluster" "carshub_ecs_staging_us_east_1" {
  cluster_name = "carshub-ecs-cluster-staging-${var.region}"
}

data "aws_ecs_service" "carshub_ecs_service_frontend_staging_us_east_1" {
  cluster_arn  = data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.arn
  service_name = "ecs_frontend"
}

data "aws_ecs_service" "carshub_ecs_service_backend_staging_us_east_1" {
  cluster_arn  = data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.arn
  service_name = "ecs_backend"
}

data "aws_lb" "carshub_frontend_lb_staging" {
  name = "carshub-frontend-lb-staging-${var.region}"
}

data "aws_lb" "carshub_backend_lb_staging" {
  name = "carshub-backend-lb-staging-${var.region}"
}

data "aws_lb_listener" "carshub_frontend_lb_listener_staging" {
  load_balancer_arn = data.aws_lb.carshub_frontend_lb_staging.arn
  port              = 80
}

data "aws_lb_listener" "carshub_backend_lb_listener_staging" {
  load_balancer_arn = data.aws_lb.carshub_backend_lb_staging.arn
  port              = 80
}

data "aws_lb_target_group" "carshub_frontend_blue_tg_staging" {
  name = "carshub-fe-blue-staging"
}

data "aws_lb_target_group" "carshub_frontend_green_tg_staging" {
  name = "carshub-fe-green-staging"
}

data "aws_lb_target_group" "carshub_backend_blue_tg_staging" {
  name = "carshub-be-blue-staging"
}

data "aws_lb_target_group" "carshub_backend_green_tg_staging" {
  name = "carshub-be-green-staging"
}

# ---- Production ----
data "aws_ecr_repository" "carshub_frontend_ecr_prod_us_east_1" {
  name = "carshub-frontend-registry-prod-${var.region}"
}

data "aws_ecr_repository" "carshub_backend_ecr_prod_us_east_1" {
  name = "carshub-backend-registry-prod-${var.region}"
}

data "aws_ecs_cluster" "carshub_ecs_prod_us_east_1" {
  cluster_name = "carshub-ecs-cluster-prod-${var.region}"
}

data "aws_ecs_service" "carshub_ecs_service_frontend_prod_us_east_1" {
  cluster_arn  = data.aws_ecs_cluster.carshub_ecs_prod_us_east_1.arn
  service_name = "ecs_frontend"
}

data "aws_ecs_service" "carshub_ecs_service_backend_prod_us_east_1" {
  cluster_arn  = data.aws_ecs_cluster.carshub_ecs_prod_us_east_1.arn
  service_name = "ecs_backend"
}

data "aws_lb" "carshub_frontend_lb_prod" {
  name = "carshub-front-lb-prod-${var.region}"
}

data "aws_lb" "carshub_backend_lb_prod" {
  name = "carshub-back-lb-prod-${var.region}"
}

data "aws_lb_listener" "carshub_frontend_lb_listener_prod" {
  load_balancer_arn = data.aws_lb.carshub_frontend_lb_prod.arn
  port              = var.prod_frontend_listener_port
}

data "aws_lb_listener" "carshub_backend_lb_listener_prod" {
  load_balancer_arn = data.aws_lb.carshub_backend_lb_prod.arn
  port              = 80
}

data "aws_lb_target_group" "carshub_frontend_blue_tg_prod" {
  name = "carshub-fe-blue-prod"
}

data "aws_lb_target_group" "carshub_frontend_green_tg_prod" {
  name = "carshub-fe-green-prod"
}

data "aws_lb_target_group" "carshub_backend_blue_tg_prod" {
  name = "carshub-be-blue-prod"
}

data "aws_lb_target_group" "carshub_backend_green_tg_prod" {
  name = "carshub-be-green-prod"
}

# -----------------------------------------------------------------------------------------
# KMS Key — Encrypt Pipeline Artifacts, Logs, and Security Reports
# -----------------------------------------------------------------------------------------
resource "aws_kms_key" "pipeline_key" {
  description             = "KMS key for CarsHub CI/CD pipeline artifact encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableRootIAMManagement"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${local.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid    = "AllowAWSServices"
        Effect = "Allow"
        Principal = {
          Service = [
            "s3.amazonaws.com",
            "codebuild.amazonaws.com",
            "codepipeline.amazonaws.com",
            "codedeploy.amazonaws.com",
            "sns.amazonaws.com",
            "events.amazonaws.com"
          ]
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "carshub-pipeline-kms-key"
  }
}

resource "aws_kms_alias" "pipeline_key_alias" {
  name          = "alias/carshub-pipeline-key"
  target_key_id = aws_kms_key.pipeline_key.key_id
}

# -----------------------------------------------------------------------------------------
# SNS Topics — Pipeline Approvals, Failures & Security Alerts
# -----------------------------------------------------------------------------------------
module "carshub_infra_alarm_notifications" {
  source     = "./modules/sns"
  topic_name = "carshub-infra-alarm-notification-topic"
  subscriptions = [
    {
      protocol = "email"
      endpoint = var.notification_email
    }
  ]
}

resource "aws_sns_topic_policy" "infra_alarm_notifications_policy" {
  arn = module.carshub_infra_alarm_notifications.topic_arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowEventBridgeAndCloudWatchPublish"
        Effect    = "Allow"
        Principal = { Service = ["events.amazonaws.com", "cloudwatch.amazonaws.com"] }
        Action    = "sns:Publish"
        Resource  = module.carshub_infra_alarm_notifications.topic_arn
      }
    ]
  })
}

module "carshub_security_notifications" {
  source     = "./modules/sns"
  topic_name = "carshub-security-notification-topic"
  subscriptions = [
    {
      protocol = "email"
      endpoint = var.notification_email
    }
  ]
}

# -----------------------------------------------------------------------------------------
# S3 Buckets — Artifact Stores, Cache & Security Reports (KMS Encrypted)
# -----------------------------------------------------------------------------------------
module "codebuild_cache_bucket" {
  source                  = "./modules/s3"
  bucket_name             = "carshub-codebuild-cache-${local.account_id}"
  objects                 = []
  bucket_policy           = ""
  versioning_enabled      = "Enabled"
  force_destroy           = true
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  kms_key_arn             = aws_kms_key.pipeline_key.arn
}

module "carshub_frontend_codepipeline_bucket" {
  source                  = "./modules/s3"
  bucket_name             = "carshub-frontend-pipeline-${local.account_id}"
  objects                 = []
  bucket_policy           = ""
  versioning_enabled      = "Enabled"
  force_destroy           = true
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  kms_key_arn             = aws_kms_key.pipeline_key.arn
}

module "carshub_backend_codepipeline_bucket" {
  source                  = "./modules/s3"
  bucket_name             = "carshub-backend-pipeline-${local.account_id}"
  objects                 = []
  bucket_policy           = ""
  versioning_enabled      = "Enabled"
  force_destroy           = true
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  kms_key_arn             = aws_kms_key.pipeline_key.arn
}

module "carshub_security_reports_bucket" {
  source                  = "./modules/s3"
  bucket_name             = "carshub-security-reports-${local.account_id}"
  objects                 = []
  bucket_policy           = ""
  versioning_enabled      = "Enabled"
  force_destroy           = false
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  kms_key_arn             = aws_kms_key.pipeline_key.arn
}

# -----------------------------------------------------------------------------------------
# GitHub CodeStar Connection (Shared by Frontend & Backend Pipelines)
# -----------------------------------------------------------------------------------------
resource "aws_codestarconnections_connection" "carshub_codepipeline_codestar_connection" {
  name          = "carshub-codestar-connection"
  provider_type = "GitHub"
}

# -----------------------------------------------------------------------------------------
# CloudWatch Alarms — ALB 5XX Monitoring for CodeDeploy Blue/Green Auto-Rollback
# -----------------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "frontend_staging_5xx_rollback" {
  count               = var.enable_rollback_alarms ? 1 : 0
  alarm_name          = "carshub-frontend-staging-alb-5xx-rollback"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 10
  treat_missing_data  = "notBreaching"
  alarm_description   = "Triggers CodeDeploy rollback if Staging Frontend ALB 5XX errors spike"
  alarm_actions       = [module.carshub_infra_alarm_notifications.topic_arn]
  dimensions = {
    LoadBalancer = data.aws_lb.carshub_frontend_lb_staging.arn_suffix
  }
}

resource "aws_cloudwatch_metric_alarm" "backend_staging_5xx_rollback" {
  count               = var.enable_rollback_alarms ? 1 : 0
  alarm_name          = "carshub-backend-staging-alb-5xx-rollback"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 10
  treat_missing_data  = "notBreaching"
  alarm_description   = "Triggers CodeDeploy rollback if Staging Backend ALB 5XX errors spike"
  alarm_actions       = [module.carshub_infra_alarm_notifications.topic_arn]
  dimensions = {
    LoadBalancer = data.aws_lb.carshub_backend_lb_staging.arn_suffix
  }
}

resource "aws_cloudwatch_metric_alarm" "frontend_prod_5xx_rollback" {
  count               = var.enable_rollback_alarms ? 1 : 0
  alarm_name          = "carshub-frontend-prod-alb-5xx-rollback"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 10
  treat_missing_data  = "notBreaching"
  alarm_description   = "Triggers CodeDeploy rollback if Production Frontend ALB 5XX errors spike"
  alarm_actions       = [module.carshub_infra_alarm_notifications.topic_arn]
  dimensions = {
    LoadBalancer = data.aws_lb.carshub_frontend_lb_prod.arn_suffix
  }
}

resource "aws_cloudwatch_metric_alarm" "backend_prod_5xx_rollback" {
  count               = var.enable_rollback_alarms ? 1 : 0
  alarm_name          = "carshub-backend-prod-alb-5xx-rollback"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 10
  treat_missing_data  = "notBreaching"
  alarm_description   = "Triggers CodeDeploy rollback if Production Backend ALB 5XX errors spike"
  alarm_actions       = [module.carshub_infra_alarm_notifications.topic_arn]
  dimensions = {
    LoadBalancer = data.aws_lb.carshub_backend_lb_prod.arn_suffix
  }
}

# -----------------------------------------------------------------------------------------
# IAM Roles — CodeBuild, CodeDeploy, CodePipeline
# -----------------------------------------------------------------------------------------
module "carshub_codebuild_iam_role" {
  source             = "./modules/iam"
  role_name          = "carshub-codebuild-role"
  role_description   = "IAM role for CarsHub CodeBuild (SAST/SCA, Docker build, Trivy scan, ECR push/promote)"
  policy_name        = "carshub-codebuild-policy"
  policy_description = "IAM policy for CarsHub CodeBuild"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Principal = { Service = "codebuild.amazonaws.com" }
        Effect    = "Allow"
      }
    ]
  })
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "CloudWatchLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:${var.region}:${local.account_id}:log-group:/aws/codebuild/carshub-*:*"
      },
      {
        Sid    = "ArtifactsAndCacheS3"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:GetObjectVersion",
          "s3:GetBucketAcl",
          "s3:GetBucketLocation"
        ]
        Resource = [
          module.codebuild_cache_bucket.arn,
          "${module.codebuild_cache_bucket.arn}/*",
          module.carshub_frontend_codepipeline_bucket.arn,
          "${module.carshub_frontend_codepipeline_bucket.arn}/*",
          module.carshub_backend_codepipeline_bucket.arn,
          "${module.carshub_backend_codepipeline_bucket.arn}/*"
        ]
      },
      {
        Sid      = "SecurityReportsS3"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject"]
        Resource = [module.carshub_security_reports_bucket.arn, "${module.carshub_security_reports_bucket.arn}/*"]
      },
      {
        Sid      = "ECRAuth"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "ECRPushAndPromote"
        Effect = "Allow"
        Action = [
          "ecr:BatchGetImage",
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeImages",
          "ecr:DescribeRepositories",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:ListImages",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
        Resource = [
          data.aws_ecr_repository.carshub_frontend_ecr_staging_us_east_1.arn,
          data.aws_ecr_repository.carshub_backend_ecr_staging_us_east_1.arn,
          data.aws_ecr_repository.carshub_frontend_ecr_prod_us_east_1.arn,
          data.aws_ecr_repository.carshub_backend_ecr_prod_us_east_1.arn
        ]
      },
      {
        Sid      = "ECSReadTaskDefinitions"
        Effect   = "Allow"
        Action   = ["ecs:DescribeServices", "ecs:DescribeTaskDefinition"]
        Resource = "*"
      },
      {
        Sid      = "CodeStarConnection"
        Effect   = "Allow"
        Action   = ["codestar-connections:UseConnection"]
        Resource = aws_codestarconnections_connection.carshub_codepipeline_codestar_connection.arn
      },
      {
        Sid      = "KMS"
        Effect   = "Allow"
        Action   = ["kms:Decrypt", "kms:GenerateDataKey*", "kms:DescribeKey"]
        Resource = aws_kms_key.pipeline_key.arn
      },
      {
        Sid      = "SNSSecurityAlerts"
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = module.carshub_security_notifications.topic_arn
      }
    ]
  })
}

module "carshub_codedeploy_role" {
  source           = "./modules/iam"
  role_name        = "carshub-codedeploy-ecs-role"
  role_description = "IAM service role for AWS CodeDeploy ECS Blue/Green deployments"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Principal = { Service = "codedeploy.amazonaws.com" }
        Effect    = "Allow"
      }
    ]
  })
  managed_policy_arns = [
    "arn:aws:iam::aws:policy/AWSCodeDeployRoleForECS"
  ]
}

module "carshub_codepipeline_role" {
  source             = "./modules/iam"
  role_name          = "carshub-codepipeline-role"
  role_description   = "IAM role for CarsHub CodePipeline (S3, CodeBuild, CodeDeployToECS, CodeStar)"
  policy_name        = "carshub-codepipeline-policy"
  policy_description = "IAM policy for CarsHub CodePipeline"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Principal = { Service = "codepipeline.amazonaws.com" }
        Effect    = "Allow"
      }
    ]
  })
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ArtifactBuckets"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:GetBucketVersioning",
          "s3:PutObjectAcl",
          "s3:PutObject"
        ]
        Resource = [
          module.carshub_frontend_codepipeline_bucket.arn,
          "${module.carshub_frontend_codepipeline_bucket.arn}/*",
          module.carshub_backend_codepipeline_bucket.arn,
          "${module.carshub_backend_codepipeline_bucket.arn}/*"
        ]
      },
      {
        Sid      = "KMS"
        Effect   = "Allow"
        Action   = ["kms:Decrypt", "kms:GenerateDataKey*", "kms:DescribeKey"]
        Resource = aws_kms_key.pipeline_key.arn
      },
      {
        Sid      = "CodeStarConnection"
        Effect   = "Allow"
        Action   = ["codestar-connections:UseConnection"]
        Resource = aws_codestarconnections_connection.carshub_codepipeline_codestar_connection.arn
      },
      {
        Sid    = "CodeBuild"
        Effect = "Allow"
        Action = ["codebuild:BatchGetBuilds", "codebuild:StartBuild"]
        Resource = [
          module.carshub_codebuild_sast_frontend.arn,
          module.carshub_codebuild_sast_backend.arn,
          module.carshub_codebuild_frontend_staging.arn,
          module.carshub_codebuild_frontend_prod.arn,
          module.carshub_codebuild_backend_staging.arn,
          module.carshub_codebuild_backend_prod.arn
        ]
      },
      {
        Sid    = "CodeDeployECS"
        Effect = "Allow"
        Action = [
          "codedeploy:CreateDeployment",
          "codedeploy:GetApplication",
          "codedeploy:GetApplicationRevision",
          "codedeploy:GetDeployment",
          "codedeploy:GetDeploymentConfig",
          "codedeploy:RegisterApplicationRevision"
        ]
        Resource = "*"
      },
      {
        Sid      = "ECSTaskDefinition"
        Effect   = "Allow"
        Action   = ["ecs:RegisterTaskDefinition", "ecs:DescribeTaskDefinition"]
        Resource = "*"
      },
      {
        Sid      = "PassECSTaskRoles"
        Effect   = "Allow"
        Action   = ["iam:PassRole"]
        Resource = "arn:aws:iam::${local.account_id}:role/carshub-ecs-*"
        Condition = {
          StringEqualsIfExists = {
            "iam:PassedToService" = "ecs-tasks.amazonaws.com"
          }
        }
      },
      {
        Sid      = "SNSApprovalNotifications"
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = module.carshub_infra_alarm_notifications.topic_arn
      }
    ]
  })
}

# -----------------------------------------------------------------------------------------
# CodeBuild — SAST & SCA (Frontend + Backend)
# -----------------------------------------------------------------------------------------
module "carshub_codebuild_sast_frontend" {
  source                        = "./modules/devops/codebuild"
  codebuild_project_name        = "carshub-sast-frontend"
  codebuild_project_description = "SAST and SCA scan for CarsHub frontend (${var.frontend_app_dir})"
  role                          = module.carshub_codebuild_iam_role.arn
  encryption_key                = aws_kms_key.pipeline_key.arn
  build_timeout                 = 30
  cache_bucket_name             = module.codebuild_cache_bucket.bucket
  cloudwatch_group_name         = "/aws/codebuild/carshub-sast-frontend"
  cloudwatch_stream_name        = "carshub-sast-frontend-stream"
  compute_type                  = "BUILD_GENERAL1_SMALL"
  env_image                     = "aws/codebuild/amazonlinux2-x86_64-standard:5.0"
  env_type                      = "LINUX_CONTAINER"
  privileged_mode               = false
  artifacts_type                = "CODEPIPELINE"
  source_type                   = "CODEPIPELINE"
  environment_variables = [
    { name = "REPORTS_BUCKET", value = module.carshub_security_reports_bucket.bucket },
    { name = "SNS_TOPIC_ARN", value = module.carshub_security_notifications.topic_arn },
    { name = "APP_DIR", value = var.frontend_app_dir }
  ]
  buildspec = <<-BUILDSPEC
    version: 0.2
    phases:
      install:
        runtime-versions:
          nodejs: 18
        commands:
          - pip3 install semgrep --quiet
      pre_build:
        commands:
          - cd $APP_DIR
          - echo "=== SCA - npm audit (production dependencies) ==="
          - npm audit --omit=dev --json > npm-audit.json || true
          - echo "=== SAST - Semgrep ==="
          - semgrep --config=p/owasp-top-ten --config=p/secrets --config=p/javascript --config=p/react --json --output semgrep-results.json . || true
      build:
        commands:
          - |
            CRITICAL_SAST=$(python3 -c "
            import json
            try:
                data=json.load(open('semgrep-results.json'))
                print(len([r for r in data.get('results',[]) if r.get('extra',{}).get('severity') in ['ERROR','CRITICAL']]))
            except Exception:
                print(0)
            ")
            CRITICAL_SCA=$(python3 -c "
            import json
            try:
                data=json.load(open('npm-audit.json'))
                print(data.get('metadata',{}).get('vulnerabilities',{}).get('critical',0))
            except Exception:
                print(0)
            ")
            echo "Critical SAST: $CRITICAL_SAST | Critical SCA: $CRITICAL_SCA"
            if [ "$CRITICAL_SAST" -gt "0" ]; then
              aws sns publish --topic-arn $SNS_TOPIC_ARN \
                --message "SECURITY ALERT: $CRITICAL_SAST critical SAST findings in carshub-frontend. Review s3://$REPORTS_BUCKET/sast/frontend/" \
                --subject "CarsHub SAST Alert - Frontend"
              exit 1
            fi
      post_build:
        commands:
          - aws s3 cp semgrep-results.json s3://$REPORTS_BUCKET/sast/frontend/semgrep-$CODEBUILD_BUILD_NUMBER.json || true
          - aws s3 cp npm-audit.json s3://$REPORTS_BUCKET/sca/frontend/npm-audit-$CODEBUILD_BUILD_NUMBER.json || true
  BUILDSPEC
}

module "carshub_codebuild_sast_backend" {
  source                        = "./modules/devops/codebuild"
  codebuild_project_name        = "carshub-sast-backend"
  codebuild_project_description = "SAST and SCA scan for CarsHub backend (${var.backend_app_dir})"
  role                          = module.carshub_codebuild_iam_role.arn
  encryption_key                = aws_kms_key.pipeline_key.arn
  build_timeout                 = 30
  cache_bucket_name             = module.codebuild_cache_bucket.bucket
  cloudwatch_group_name         = "/aws/codebuild/carshub-sast-backend"
  cloudwatch_stream_name        = "carshub-sast-backend-stream"
  compute_type                  = "BUILD_GENERAL1_SMALL"
  env_image                     = "aws/codebuild/amazonlinux2-x86_64-standard:5.0"
  env_type                      = "LINUX_CONTAINER"
  privileged_mode               = false
  artifacts_type                = "CODEPIPELINE"
  source_type                   = "CODEPIPELINE"
  environment_variables = [
    { name = "REPORTS_BUCKET", value = module.carshub_security_reports_bucket.bucket },
    { name = "SNS_TOPIC_ARN", value = module.carshub_security_notifications.topic_arn },
    { name = "APP_DIR", value = var.backend_app_dir }
  ]
  buildspec = <<-BUILDSPEC
    version: 0.2
    phases:
      install:
        runtime-versions:
          nodejs: 18
        commands:
          - pip3 install semgrep --quiet
      pre_build:
        commands:
          - cd $APP_DIR
          - echo "=== SCA - npm audit (production dependencies) ==="
          - npm audit --omit=dev --json > npm-audit.json || true
          - echo "=== SAST - Semgrep ==="
          - semgrep --config=p/owasp-top-ten --config=p/secrets --config=p/nodejs --config=p/typescript --json --output semgrep-results.json . || true
      build:
        commands:
          - |
            CRITICAL_SAST=$(python3 -c "
            import json
            try:
                data=json.load(open('semgrep-results.json'))
                print(len([r for r in data.get('results',[]) if r.get('extra',{}).get('severity') in ['ERROR','CRITICAL']]))
            except Exception:
                print(0)
            ")
            CRITICAL_SCA=$(python3 -c "
            import json
            try:
                data=json.load(open('npm-audit.json'))
                print(data.get('metadata',{}).get('vulnerabilities',{}).get('critical',0))
            except Exception:
                print(0)
            ")
            echo "Critical SAST: $CRITICAL_SAST | Critical SCA: $CRITICAL_SCA"
            if [ "$CRITICAL_SAST" -gt "0" ]; then
              aws sns publish --topic-arn $SNS_TOPIC_ARN \
                --message "SECURITY ALERT: SAST=$CRITICAL_SAST critical findings, SCA=$CRITICAL_SCA critical vulns in carshub-backend" \
                --subject "CarsHub Security Alert - Backend"
              exit 1
            fi
      post_build:
        commands:
          - aws s3 cp semgrep-results.json s3://$REPORTS_BUCKET/sast/backend/semgrep-$CODEBUILD_BUILD_NUMBER.json || true
          - aws s3 cp npm-audit.json s3://$REPORTS_BUCKET/sca/backend/npm-audit-$CODEBUILD_BUILD_NUMBER.json || true
  BUILDSPEC
}

# -----------------------------------------------------------------------------------------
# CodeBuild — Frontend Staging & Production Builds (Docker + Trivy + ECS Blue/Green Specs)
# -----------------------------------------------------------------------------------------
module "carshub_codebuild_frontend_staging" {
  source                        = "./modules/devops/codebuild"
  codebuild_project_name        = "carshub-codebuild-frontend-staging"
  codebuild_project_description = "Build, scan, push Staging frontend image and generate CodeDeploy ECS artifacts"
  role                          = module.carshub_codebuild_iam_role.arn
  encryption_key                = aws_kms_key.pipeline_key.arn
  build_timeout                 = 60
  cache_bucket_name             = module.codebuild_cache_bucket.bucket
  cloudwatch_group_name         = "/aws/codebuild/carshub-codebuild-frontend-staging"
  cloudwatch_stream_name        = "carshub-codebuild-frontend-staging-stream"
  compute_type                  = "BUILD_GENERAL1_SMALL"
  env_image                     = "aws/codebuild/amazonlinux2-x86_64-standard:5.0"
  env_type                      = "LINUX_CONTAINER"
  privileged_mode               = true
  artifacts_type                = "CODEPIPELINE"
  source_type                   = "CODEPIPELINE"
  environment_variables = [
    { name = "ACCOUNT_ID", value = local.account_id },
    { name = "REGION", value = var.region },
    { name = "REPO_URI", value = data.aws_ecr_repository.carshub_frontend_ecr_staging_us_east_1.repository_url },
    { name = "APP_DIR", value = var.frontend_app_dir },
    { name = "BASE_URL", value = "http://${data.aws_lb.carshub_backend_lb_staging.dns_name}" },
    { name = "CDN_URL", value = var.cdn_url },
    { name = "ECS_CLUSTER", value = data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.cluster_name },
    { name = "ECS_SERVICE", value = data.aws_ecs_service.carshub_ecs_service_frontend_staging_us_east_1.service_name },
    { name = "CONTAINER_NAME", value = "ecs_frontend" },
    { name = "CONTAINER_PORT", value = "3000" },
    { name = "REPORTS_BUCKET", value = module.carshub_security_reports_bucket.bucket },
    { name = "SNS_TOPIC_ARN", value = module.carshub_security_notifications.topic_arn }
  ]
  buildspec = <<-BUILDSPEC
    version: 0.2
    phases:
      pre_build:
        commands:
          - WORK_ROOT=$(pwd)
          - aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com
          - COMMIT_HASH=$(echo $CODEBUILD_RESOLVED_SOURCE_VERSION | cut -c1-8)
          - IMAGE_TAG="v-$COMMIT_HASH-$CODEBUILD_BUILD_NUMBER"
      build:
        commands:
          - cd $WORK_ROOT/$APP_DIR
          - printf 'BASE_URL=%s\nCDN_URL=%s\n' "$BASE_URL" "$CDN_URL" > .env
          - docker build -t $REPO_URI:$IMAGE_TAG .
          - curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin
          - trivy image --exit-code 0 --severity HIGH,CRITICAL --format json --output $WORK_ROOT/trivy-results.json $REPO_URI:$IMAGE_TAG || true
          - |
            CRITICAL=$(python3 -c "
            import json
            try:
                data=json.load(open('$WORK_ROOT/trivy-results.json'))
                print(sum(len([v for v in r.get('Vulnerabilities',[]) if v.get('Severity')=='CRITICAL']) for r in data.get('Results',[]) if r.get('Vulnerabilities')))
            except Exception:
                print(0)
            ")
            echo "Critical image vulnerabilities: $CRITICAL"
            if [ "$CRITICAL" -gt "0" ]; then
              aws sns publish --topic-arn $SNS_TOPIC_ARN \
                --message "SECURITY ALERT: $CRITICAL CRITICAL CVEs in carshub-frontend staging image $IMAGE_TAG" \
                --subject "CarsHub Image Scan Alert - Frontend Staging"
              exit 1
            fi
      post_build:
        commands:
          - cd $WORK_ROOT
          - docker push $REPO_URI:$IMAGE_TAG
          - aws s3 cp trivy-results.json s3://$REPORTS_BUCKET/image-scan/frontend-staging/trivy-$IMAGE_TAG.json || true
          - printf '{"ImageURI":"%s:%s"}\n' "$REPO_URI" "$IMAGE_TAG" > imageDetail.json
          - |
            python3 - << 'PYEOF'
            import json, subprocess, os
            svc = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-services",
                "--cluster", os.environ["ECS_CLUSTER"],
                "--services", os.environ["ECS_SERVICE"]
            ]))
            td_arn = svc["services"][0]["taskDefinition"]
            td = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-task-definition",
                "--task-definition", td_arn,
                "--query", "taskDefinition"
            ]))
            for k in ["taskDefinitionArn","revision","status","requiresAttributes","placementConstraints","compatibilities","registeredAt","registeredBy","deregisteredAt"]:
                td.pop(k, None)
            for c in td["containerDefinitions"]:
                if c["name"] == os.environ["CONTAINER_NAME"]:
                    c["image"] = "<IMAGE1_NAME>"
            with open("taskdef.json", "w") as f:
                json.dump(td, f, indent=2)
            PYEOF
          - |
            cat > appspec.yaml << EOF
            version: 0.0
            Resources:
              - TargetService:
                  Type: AWS::ECS::Service
                  Properties:
                    TaskDefinition: <TASK_DEFINITION>
                    LoadBalancerInfo:
                      ContainerName: "$CONTAINER_NAME"
                      ContainerPort: $CONTAINER_PORT
                    PlatformVersion: "LATEST"
            EOF
    artifacts:
      files:
        - imageDetail.json
        - taskdef.json
        - appspec.yaml
  BUILDSPEC
}

module "carshub_codebuild_frontend_prod" {
  source                        = "./modules/devops/codebuild"
  codebuild_project_name        = "carshub-codebuild-frontend-prod"
  codebuild_project_description = "Build, scan, push Production frontend image and generate CodeDeploy ECS artifacts"
  role                          = module.carshub_codebuild_iam_role.arn
  encryption_key                = aws_kms_key.pipeline_key.arn
  build_timeout                 = 60
  cache_bucket_name             = module.codebuild_cache_bucket.bucket
  cloudwatch_group_name         = "/aws/codebuild/carshub-codebuild-frontend-prod"
  cloudwatch_stream_name        = "carshub-codebuild-frontend-prod-stream"
  compute_type                  = "BUILD_GENERAL1_SMALL"
  env_image                     = "aws/codebuild/amazonlinux2-x86_64-standard:5.0"
  env_type                      = "LINUX_CONTAINER"
  privileged_mode               = true
  artifacts_type                = "CODEPIPELINE"
  source_type                   = "CODEPIPELINE"
  environment_variables = [
    { name = "ACCOUNT_ID", value = local.account_id },
    { name = "REGION", value = var.region },
    { name = "REPO_URI", value = data.aws_ecr_repository.carshub_frontend_ecr_prod_us_east_1.repository_url },
    { name = "APP_DIR", value = var.frontend_app_dir },
    { name = "BASE_URL", value = "http://${data.aws_lb.carshub_backend_lb_prod.dns_name}" },
    { name = "CDN_URL", value = var.cdn_url },
    { name = "ECS_CLUSTER", value = data.aws_ecs_cluster.carshub_ecs_prod_us_east_1.cluster_name },
    { name = "ECS_SERVICE", value = data.aws_ecs_service.carshub_ecs_service_frontend_prod_us_east_1.service_name },
    { name = "CONTAINER_NAME", value = "ecs_frontend" },
    { name = "CONTAINER_PORT", value = "3000" },
    { name = "REPORTS_BUCKET", value = module.carshub_security_reports_bucket.bucket },
    { name = "SNS_TOPIC_ARN", value = module.carshub_security_notifications.topic_arn }
  ]
  buildspec = <<-BUILDSPEC
    version: 0.2
    phases:
      pre_build:
        commands:
          - WORK_ROOT=$(pwd)
          - aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com
          - COMMIT_HASH=$(echo $CODEBUILD_RESOLVED_SOURCE_VERSION | cut -c1-8)
          - IMAGE_TAG="v-$COMMIT_HASH-$CODEBUILD_BUILD_NUMBER"
      build:
        commands:
          - cd $WORK_ROOT/$APP_DIR
          - printf 'BASE_URL=%s\nCDN_URL=%s\n' "$BASE_URL" "$CDN_URL" > .env
          - docker build -t $REPO_URI:$IMAGE_TAG .
          - curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin
          - trivy image --exit-code 0 --severity HIGH,CRITICAL --format json --output $WORK_ROOT/trivy-results.json $REPO_URI:$IMAGE_TAG || true
          - |
            CRITICAL=$(python3 -c "
            import json
            try:
                data=json.load(open('$WORK_ROOT/trivy-results.json'))
                print(sum(len([v for v in r.get('Vulnerabilities',[]) if v.get('Severity')=='CRITICAL']) for r in data.get('Results',[]) if r.get('Vulnerabilities')))
            except Exception:
                print(0)
            ")
            echo "Critical image vulnerabilities: $CRITICAL"
            if [ "$CRITICAL" -gt "0" ]; then
              aws sns publish --topic-arn $SNS_TOPIC_ARN \
                --message "SECURITY ALERT: $CRITICAL CRITICAL CVEs in carshub-frontend prod image $IMAGE_TAG" \
                --subject "CarsHub Image Scan Alert - Frontend Prod"
              exit 1
            fi
      post_build:
        commands:
          - cd $WORK_ROOT
          - docker push $REPO_URI:$IMAGE_TAG
          - aws s3 cp trivy-results.json s3://$REPORTS_BUCKET/image-scan/frontend-prod/trivy-$IMAGE_TAG.json || true
          - printf '{"ImageURI":"%s:%s"}\n' "$REPO_URI" "$IMAGE_TAG" > imageDetail.json
          - |
            python3 - << 'PYEOF'
            import json, subprocess, os
            svc = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-services",
                "--cluster", os.environ["ECS_CLUSTER"],
                "--services", os.environ["ECS_SERVICE"]
            ]))
            td_arn = svc["services"][0]["taskDefinition"]
            td = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-task-definition",
                "--task-definition", td_arn,
                "--query", "taskDefinition"
            ]))
            for k in ["taskDefinitionArn","revision","status","requiresAttributes","placementConstraints","compatibilities","registeredAt","registeredBy","deregisteredAt"]:
                td.pop(k, None)
            for c in td["containerDefinitions"]:
                if c["name"] == os.environ["CONTAINER_NAME"]:
                    c["image"] = "<IMAGE1_NAME>"
            with open("taskdef.json", "w") as f:
                json.dump(td, f, indent=2)
            PYEOF
          - |
            cat > appspec.yaml << EOF
            version: 0.0
            Resources:
              - TargetService:
                  Type: AWS::ECS::Service
                  Properties:
                    TaskDefinition: <TASK_DEFINITION>
                    LoadBalancerInfo:
                      ContainerName: "$CONTAINER_NAME"
                      ContainerPort: $CONTAINER_PORT
                    PlatformVersion: "LATEST"
            EOF
    artifacts:
      files:
        - imageDetail.json
        - taskdef.json
        - appspec.yaml
  BUILDSPEC
}

# -----------------------------------------------------------------------------------------
# CodeBuild — Backend Staging Build & Production Immutable Image Promotion
# -----------------------------------------------------------------------------------------
module "carshub_codebuild_backend_staging" {
  source                        = "./modules/devops/codebuild"
  codebuild_project_name        = "carshub-codebuild-backend-staging"
  codebuild_project_description = "Build, scan, push Staging backend image and generate CodeDeploy ECS artifacts"
  role                          = module.carshub_codebuild_iam_role.arn
  encryption_key                = aws_kms_key.pipeline_key.arn
  build_timeout                 = 60
  cache_bucket_name             = module.codebuild_cache_bucket.bucket
  cloudwatch_group_name         = "/aws/codebuild/carshub-codebuild-backend-staging"
  cloudwatch_stream_name        = "carshub-codebuild-backend-staging-stream"
  compute_type                  = "BUILD_GENERAL1_SMALL"
  env_image                     = "aws/codebuild/amazonlinux2-x86_64-standard:5.0"
  env_type                      = "LINUX_CONTAINER"
  privileged_mode               = true
  artifacts_type                = "CODEPIPELINE"
  source_type                   = "CODEPIPELINE"
  environment_variables = [
    { name = "ACCOUNT_ID", value = local.account_id },
    { name = "REGION", value = var.region },
    { name = "REPO_URI", value = data.aws_ecr_repository.carshub_backend_ecr_staging_us_east_1.repository_url },
    { name = "APP_DIR", value = var.backend_app_dir },
    { name = "ECS_CLUSTER", value = data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.cluster_name },
    { name = "ECS_SERVICE", value = data.aws_ecs_service.carshub_ecs_service_backend_staging_us_east_1.service_name },
    { name = "CONTAINER_NAME", value = "ecs_backend" },
    { name = "CONTAINER_PORT", value = "3000" },
    { name = "REPORTS_BUCKET", value = module.carshub_security_reports_bucket.bucket },
    { name = "SNS_TOPIC_ARN", value = module.carshub_security_notifications.topic_arn }
  ]
  buildspec = <<-BUILDSPEC
    version: 0.2
    phases:
      pre_build:
        commands:
          - WORK_ROOT=$(pwd)
          - aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com
          - COMMIT_HASH=$(echo $CODEBUILD_RESOLVED_SOURCE_VERSION | cut -c1-8)
          - IMAGE_TAG="v-$COMMIT_HASH-$CODEBUILD_BUILD_NUMBER"
      build:
        commands:
          - cd $WORK_ROOT/$APP_DIR
          - docker build -t $REPO_URI:$IMAGE_TAG .
          - curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin
          - trivy image --exit-code 0 --severity HIGH,CRITICAL --format json --output $WORK_ROOT/trivy-results.json $REPO_URI:$IMAGE_TAG || true
          - |
            CRITICAL=$(python3 -c "
            import json
            try:
                data=json.load(open('$WORK_ROOT/trivy-results.json'))
                print(sum(len([v for v in r.get('Vulnerabilities',[]) if v.get('Severity')=='CRITICAL']) for r in data.get('Results',[]) if r.get('Vulnerabilities')))
            except Exception:
                print(0)
            ")
            echo "Critical image vulnerabilities: $CRITICAL"
            if [ "$CRITICAL" -gt "0" ]; then
              aws sns publish --topic-arn $SNS_TOPIC_ARN \
                --message "SECURITY ALERT: $CRITICAL CRITICAL CVEs in carshub-backend staging image $IMAGE_TAG" \
                --subject "CarsHub Image Scan Alert - Backend Staging"
              exit 1
            fi
      post_build:
        commands:
          - cd $WORK_ROOT
          - docker push $REPO_URI:$IMAGE_TAG
          - aws s3 cp trivy-results.json s3://$REPORTS_BUCKET/image-scan/backend-staging/trivy-$IMAGE_TAG.json || true
          - printf '{"ImageURI":"%s:%s"}\n' "$REPO_URI" "$IMAGE_TAG" > imageDetail.json
          - |
            python3 - << 'PYEOF'
            import json, subprocess, os
            svc = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-services",
                "--cluster", os.environ["ECS_CLUSTER"],
                "--services", os.environ["ECS_SERVICE"]
            ]))
            td_arn = svc["services"][0]["taskDefinition"]
            td = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-task-definition",
                "--task-definition", td_arn,
                "--query", "taskDefinition"
            ]))
            for k in ["taskDefinitionArn","revision","status","requiresAttributes","placementConstraints","compatibilities","registeredAt","registeredBy","deregisteredAt"]:
                td.pop(k, None)
            for c in td["containerDefinitions"]:
                if c["name"] == os.environ["CONTAINER_NAME"]:
                    c["image"] = "<IMAGE1_NAME>"
            with open("taskdef.json", "w") as f:
                json.dump(td, f, indent=2)
            PYEOF
          - |
            cat > appspec.yaml << EOF
            version: 0.0
            Resources:
              - TargetService:
                  Type: AWS::ECS::Service
                  Properties:
                    TaskDefinition: <TASK_DEFINITION>
                    LoadBalancerInfo:
                      ContainerName: "$CONTAINER_NAME"
                      ContainerPort: $CONTAINER_PORT
                    PlatformVersion: "LATEST"
            EOF
    artifacts:
      files:
        - imageDetail.json
        - taskdef.json
        - appspec.yaml
  BUILDSPEC
}

module "carshub_codebuild_backend_prod" {
  source                        = "./modules/devops/codebuild"
  codebuild_project_name        = "carshub-codebuild-backend-prod"
  codebuild_project_description = "Promote tested Staging backend image to Production ECR and generate CodeDeploy ECS artifacts"
  role                          = module.carshub_codebuild_iam_role.arn
  encryption_key                = aws_kms_key.pipeline_key.arn
  build_timeout                 = 30
  cache_bucket_name             = module.codebuild_cache_bucket.bucket
  cloudwatch_group_name         = "/aws/codebuild/carshub-codebuild-backend-prod"
  cloudwatch_stream_name        = "carshub-codebuild-backend-prod-stream"
  compute_type                  = "BUILD_GENERAL1_SMALL"
  env_image                     = "aws/codebuild/amazonlinux2-x86_64-standard:5.0"
  env_type                      = "LINUX_CONTAINER"
  privileged_mode               = true
  artifacts_type                = "CODEPIPELINE"
  source_type                   = "CODEPIPELINE"
  environment_variables = [
    { name = "ACCOUNT_ID", value = local.account_id },
    { name = "REGION", value = var.region },
    { name = "PROD_REPO_URI", value = data.aws_ecr_repository.carshub_backend_ecr_prod_us_east_1.repository_url },
    { name = "ECS_CLUSTER", value = data.aws_ecs_cluster.carshub_ecs_prod_us_east_1.cluster_name },
    { name = "ECS_SERVICE", value = data.aws_ecs_service.carshub_ecs_service_backend_prod_us_east_1.service_name },
    { name = "CONTAINER_NAME", value = "ecs_backend" },
    { name = "CONTAINER_PORT", value = "3000" }
  ]
  buildspec = <<-BUILDSPEC
    version: 0.2
    phases:
      pre_build:
        commands:
          - aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com
          - |
            SRC_IMAGE_URI=$(python3 -c "import json; print(json.load(open('imageDetail.json'))['ImageURI'])")
            IMAGE_TAG=$(echo "$SRC_IMAGE_URI" | awk -F: '{print $NF}')
            echo "Promoting verified image $SRC_IMAGE_URI -> $PROD_REPO_URI:$IMAGE_TAG"
      build:
        commands:
          - docker pull "$SRC_IMAGE_URI"
          - docker tag "$SRC_IMAGE_URI" "$PROD_REPO_URI:$IMAGE_TAG"
      post_build:
        commands:
          - docker push "$PROD_REPO_URI:$IMAGE_TAG"
          - printf '{"ImageURI":"%s:%s"}\n' "$PROD_REPO_URI" "$IMAGE_TAG" > imageDetail.json
          - |
            python3 - << 'PYEOF'
            import json, subprocess, os
            svc = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-services",
                "--cluster", os.environ["ECS_CLUSTER"],
                "--services", os.environ["ECS_SERVICE"]
            ]))
            td_arn = svc["services"][0]["taskDefinition"]
            td = json.loads(subprocess.check_output([
                "aws", "ecs", "describe-task-definition",
                "--task-definition", td_arn,
                "--query", "taskDefinition"
            ]))
            for k in ["taskDefinitionArn","revision","status","requiresAttributes","placementConstraints","compatibilities","registeredAt","registeredBy","deregisteredAt"]:
                td.pop(k, None)
            for c in td["containerDefinitions"]:
                if c["name"] == os.environ["CONTAINER_NAME"]:
                    c["image"] = "<IMAGE1_NAME>"
            with open("taskdef.json", "w") as f:
                json.dump(td, f, indent=2)
            PYEOF
          - |
            cat > appspec.yaml << EOF
            version: 0.0
            Resources:
              - TargetService:
                  Type: AWS::ECS::Service
                  Properties:
                    TaskDefinition: <TASK_DEFINITION>
                    LoadBalancerInfo:
                      ContainerName: "$CONTAINER_NAME"
                      ContainerPort: $CONTAINER_PORT
                    PlatformVersion: "LATEST"
            EOF
    artifacts:
      files:
        - imageDetail.json
        - taskdef.json
        - appspec.yaml
  BUILDSPEC
}

# -----------------------------------------------------------------------------------------
# CodeDeploy — Separate ECS Blue/Green Applications & Deployment Groups
# -----------------------------------------------------------------------------------------
module "carshub_codedeploy_frontend" {
  source           = "./modules/devops/codedeploy"
  app_name         = "carshub-frontend"
  service_role_arn = module.carshub_codedeploy_role.arn

  deployment_groups = {
    staging = {
      name                             = "carshub-frontend-staging"
      deployment_config_name           = var.staging_deployment_config_name
      termination_wait_time_in_minutes = 1
      ecs_cluster_name                 = data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.cluster_name
      ecs_service_name                 = data.aws_ecs_service.carshub_ecs_service_frontend_staging_us_east_1.service_name
      prod_listener_arns               = [data.aws_lb_listener.carshub_frontend_lb_listener_staging.arn]
      blue_target_group_name           = data.aws_lb_target_group.carshub_frontend_blue_tg_staging.name
      green_target_group_name          = data.aws_lb_target_group.carshub_frontend_green_tg_staging.name
      alarm_names                      = var.enable_rollback_alarms ? [aws_cloudwatch_metric_alarm.frontend_staging_5xx_rollback[0].alarm_name] : []
    }
    prod = {
      name                             = "carshub-frontend-prod"
      deployment_config_name           = var.prod_deployment_config_name
      termination_wait_time_in_minutes = 5
      ecs_cluster_name                 = data.aws_ecs_cluster.carshub_ecs_prod_us_east_1.cluster_name
      ecs_service_name                 = data.aws_ecs_service.carshub_ecs_service_frontend_prod_us_east_1.service_name
      prod_listener_arns               = [data.aws_lb_listener.carshub_frontend_lb_listener_prod.arn]
      blue_target_group_name           = data.aws_lb_target_group.carshub_frontend_blue_tg_prod.name
      green_target_group_name          = data.aws_lb_target_group.carshub_frontend_green_tg_prod.name
      alarm_names                      = var.enable_rollback_alarms ? [aws_cloudwatch_metric_alarm.frontend_prod_5xx_rollback[0].alarm_name] : []
    }
  }
}

module "carshub_codedeploy_backend" {
  source           = "./modules/devops/codedeploy"
  app_name         = "carshub-backend"
  service_role_arn = module.carshub_codedeploy_role.arn

  deployment_groups = {
    staging = {
      name                             = "carshub-backend-staging"
      deployment_config_name           = var.staging_deployment_config_name
      termination_wait_time_in_minutes = 1
      ecs_cluster_name                 = data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.cluster_name
      ecs_service_name                 = data.aws_ecs_service.carshub_ecs_service_backend_staging_us_east_1.service_name
      prod_listener_arns               = [data.aws_lb_listener.carshub_backend_lb_listener_staging.arn]
      blue_target_group_name           = data.aws_lb_target_group.carshub_backend_blue_tg_staging.name
      green_target_group_name          = data.aws_lb_target_group.carshub_backend_green_tg_staging.name
      alarm_names                      = var.enable_rollback_alarms ? [aws_cloudwatch_metric_alarm.backend_staging_5xx_rollback[0].alarm_name] : []
    }
    prod = {
      name                             = "carshub-backend-prod"
      deployment_config_name           = var.prod_deployment_config_name
      termination_wait_time_in_minutes = 5
      ecs_cluster_name                 = data.aws_ecs_cluster.carshub_ecs_prod_us_east_1.cluster_name
      ecs_service_name                 = data.aws_ecs_service.carshub_ecs_service_backend_prod_us_east_1.service_name
      prod_listener_arns               = [data.aws_lb_listener.carshub_backend_lb_listener_prod.arn]
      blue_target_group_name           = data.aws_lb_target_group.carshub_backend_blue_tg_prod.name
      green_target_group_name          = data.aws_lb_target_group.carshub_backend_green_tg_prod.name
      alarm_names                      = var.enable_rollback_alarms ? [aws_cloudwatch_metric_alarm.backend_prod_5xx_rollback[0].alarm_name] : []
    }
  }
}

# -----------------------------------------------------------------------------------------
# Frontend CodePipeline
# Source -> SAST-SCA -> BuildStaging -> DeployStaging (CodeDeploy) -> Approval -> BuildProd -> DeployProd (CodeDeploy)
# -----------------------------------------------------------------------------------------
module "carshub_frontend_codepipeline" {
  source              = "./modules/devops/codepipeline"
  name                = "carshub-frontend-codepipeline"
  role_arn            = module.carshub_codepipeline_role.arn
  pipeline_type       = "V2"
  execution_mode      = "QUEUED"
  artifact_bucket     = module.carshub_frontend_codepipeline_bucket.bucket
  artifact_store_type = "S3"
  encryption_key_id   = aws_kms_key.pipeline_key.arn

  stages = [
    {
      name = "Source"
      actions = [
        {
          name             = "Source"
          category         = "Source"
          owner            = "AWS"
          provider         = "CodeStarSourceConnection"
          version          = "1"
          run_order        = 1
          input_artifacts  = []
          output_artifacts = ["source_output"]
          configuration = {
            FullRepositoryId     = var.github_repository
            BranchName           = var.github_branch
            ConnectionArn        = aws_codestarconnections_connection.carshub_codepipeline_codestar_connection.arn
            DetectChanges        = "true"
            OutputArtifactFormat = "CODEBUILD_CLONE_REF"
          }
        }
      ]
    },
    {
      name = "SAST-SCA"
      actions = [
        {
          name             = "StaticAnalysisAndAudit"
          category         = "Build"
          owner            = "AWS"
          provider         = "CodeBuild"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["source_output"]
          output_artifacts = ["sast_output"]
          configuration = {
            ProjectName   = module.carshub_codebuild_sast_frontend.project_name
            PrimarySource = "source_output"
          }
        }
      ]
    },
    {
      name = "BuildStaging"
      actions = [
        {
          name             = "BuildAndScanStagingImage"
          category         = "Build"
          owner            = "AWS"
          provider         = "CodeBuild"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["source_output"]
          output_artifacts = ["staging_build_output"]
          configuration = {
            ProjectName   = module.carshub_codebuild_frontend_staging.project_name
            PrimarySource = "source_output"
          }
        }
      ]
    },
    {
      name = "DeployStaging"
      actions = [
        {
          name             = "CodeDeployBlueGreenStaging"
          category         = "Deploy"
          owner            = "AWS"
          provider         = "CodeDeployToECS"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["staging_build_output"]
          output_artifacts = []
          configuration = {
            ApplicationName                = module.carshub_codedeploy_frontend.app_name
            DeploymentGroupName            = module.carshub_codedeploy_frontend.deployment_group_names["staging"]
            TaskDefinitionTemplateArtifact = "staging_build_output"
            TaskDefinitionTemplatePath     = "taskdef.json"
            AppSpecTemplateArtifact        = "staging_build_output"
            AppSpecTemplatePath            = "appspec.yaml"
            Image1ArtifactName             = "staging_build_output"
            Image1ContainerName            = "IMAGE1_NAME"
          }
        }
      ]
    },
    {
      name = "Approval"
      actions = [
        {
          name             = "ManualApproval"
          category         = "Approval"
          owner            = "AWS"
          provider         = "Manual"
          version          = "1"
          run_order        = 1
          input_artifacts  = []
          output_artifacts = []
          configuration = {
            NotificationArn    = module.carshub_infra_alarm_notifications.topic_arn
            CustomData         = "Staging Blue/Green validation complete. Approve to deploy carshub-frontend to PRODUCTION."
            ExternalEntityLink = "https://console.aws.amazon.com/ecs/v2/clusters/${data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.cluster_name}/services?region=${var.region}"
          }
        }
      ]
    },
    {
      name = "BuildProd"
      actions = [
        {
          name             = "BuildAndScanProdImage"
          category         = "Build"
          owner            = "AWS"
          provider         = "CodeBuild"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["source_output"]
          output_artifacts = ["prod_build_output"]
          configuration = {
            ProjectName   = module.carshub_codebuild_frontend_prod.project_name
            PrimarySource = "source_output"
          }
        }
      ]
    },
    {
      name = "DeployProd"
      actions = [
        {
          name             = "CodeDeployBlueGreenProd"
          category         = "Deploy"
          owner            = "AWS"
          provider         = "CodeDeployToECS"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["prod_build_output"]
          output_artifacts = []
          configuration = {
            ApplicationName                = module.carshub_codedeploy_frontend.app_name
            DeploymentGroupName            = module.carshub_codedeploy_frontend.deployment_group_names["prod"]
            TaskDefinitionTemplateArtifact = "prod_build_output"
            TaskDefinitionTemplatePath     = "taskdef.json"
            AppSpecTemplateArtifact        = "prod_build_output"
            AppSpecTemplatePath            = "appspec.yaml"
            Image1ArtifactName             = "prod_build_output"
            Image1ContainerName            = "IMAGE1_NAME"
          }
        }
      ]
    }
  ]
}

# -----------------------------------------------------------------------------------------
# Backend CodePipeline
# Source -> SAST-SCA -> BuildStaging -> DeployStaging (CodeDeploy) -> Approval -> PromoteProd -> DeployProd (CodeDeploy)
# -----------------------------------------------------------------------------------------
module "carshub_backend_codepipeline" {
  source              = "./modules/devops/codepipeline"
  name                = "carshub-backend-codepipeline"
  role_arn            = module.carshub_codepipeline_role.arn
  pipeline_type       = "V2"
  execution_mode      = "QUEUED"
  artifact_bucket     = module.carshub_backend_codepipeline_bucket.bucket
  artifact_store_type = "S3"
  encryption_key_id   = aws_kms_key.pipeline_key.arn

  stages = [
    {
      name = "Source"
      actions = [
        {
          name             = "Source"
          category         = "Source"
          owner            = "AWS"
          provider         = "CodeStarSourceConnection"
          version          = "1"
          run_order        = 1
          input_artifacts  = []
          output_artifacts = ["source_output"]
          configuration = {
            FullRepositoryId     = var.github_repository
            BranchName           = var.github_branch
            ConnectionArn        = aws_codestarconnections_connection.carshub_codepipeline_codestar_connection.arn
            DetectChanges        = "true"
            OutputArtifactFormat = "CODEBUILD_CLONE_REF"
          }
        }
      ]
    },
    {
      name = "SAST-SCA"
      actions = [
        {
          name             = "StaticAnalysisAndDependencyCheck"
          category         = "Build"
          owner            = "AWS"
          provider         = "CodeBuild"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["source_output"]
          output_artifacts = ["sast_output"]
          configuration = {
            ProjectName   = module.carshub_codebuild_sast_backend.project_name
            PrimarySource = "source_output"
          }
        }
      ]
    },
    {
      name = "BuildStaging"
      actions = [
        {
          name             = "BuildAndScanStagingImage"
          category         = "Build"
          owner            = "AWS"
          provider         = "CodeBuild"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["source_output"]
          output_artifacts = ["staging_build_output"]
          configuration = {
            ProjectName   = module.carshub_codebuild_backend_staging.project_name
            PrimarySource = "source_output"
          }
        }
      ]
    },
    {
      name = "DeployStaging"
      actions = [
        {
          name             = "CodeDeployBlueGreenStaging"
          category         = "Deploy"
          owner            = "AWS"
          provider         = "CodeDeployToECS"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["staging_build_output"]
          output_artifacts = []
          configuration = {
            ApplicationName                = module.carshub_codedeploy_backend.app_name
            DeploymentGroupName            = module.carshub_codedeploy_backend.deployment_group_names["staging"]
            TaskDefinitionTemplateArtifact = "staging_build_output"
            TaskDefinitionTemplatePath     = "taskdef.json"
            AppSpecTemplateArtifact        = "staging_build_output"
            AppSpecTemplatePath            = "appspec.yaml"
            Image1ArtifactName             = "staging_build_output"
            Image1ContainerName            = "IMAGE1_NAME"
          }
        }
      ]
    },
    {
      name = "Approval"
      actions = [
        {
          name             = "ManualApproval"
          category         = "Approval"
          owner            = "AWS"
          provider         = "Manual"
          version          = "1"
          run_order        = 1
          input_artifacts  = []
          output_artifacts = []
          configuration = {
            NotificationArn    = module.carshub_infra_alarm_notifications.topic_arn
            CustomData         = "Staging Blue/Green validation complete. Approve to promote carshub-backend to PRODUCTION."
            ExternalEntityLink = "https://console.aws.amazon.com/ecs/v2/clusters/${data.aws_ecs_cluster.carshub_ecs_staging_us_east_1.cluster_name}/services?region=${var.region}"
          }
        }
      ]
    },
    {
      name = "PromoteProd"
      actions = [
        {
          name             = "PromoteImageToProdECR"
          category         = "Build"
          owner            = "AWS"
          provider         = "CodeBuild"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["staging_build_output"]
          output_artifacts = ["prod_build_output"]
          configuration = {
            ProjectName   = module.carshub_codebuild_backend_prod.project_name
            PrimarySource = "staging_build_output"
          }
        }
      ]
    },
    {
      name = "DeployProd"
      actions = [
        {
          name             = "CodeDeployBlueGreenProd"
          category         = "Deploy"
          owner            = "AWS"
          provider         = "CodeDeployToECS"
          version          = "1"
          run_order        = 1
          input_artifacts  = ["prod_build_output"]
          output_artifacts = []
          configuration = {
            ApplicationName                = module.carshub_codedeploy_backend.app_name
            DeploymentGroupName            = module.carshub_codedeploy_backend.deployment_group_names["prod"]
            TaskDefinitionTemplateArtifact = "prod_build_output"
            TaskDefinitionTemplatePath     = "taskdef.json"
            AppSpecTemplateArtifact        = "prod_build_output"
            AppSpecTemplatePath            = "appspec.yaml"
            Image1ArtifactName             = "prod_build_output"
            Image1ContainerName            = "IMAGE1_NAME"
          }
        }
      ]
    }
  ]
}

# -----------------------------------------------------------------------------------------
# EventBridge Rules — Pipeline & CodeDeploy Failure Notifications
# -----------------------------------------------------------------------------------------
resource "aws_cloudwatch_event_rule" "codepipeline_failures" {
  name        = "carshub-codepipeline-failure-rule"
  description = "Alert via SNS whenever frontend or backend CodePipeline execution fails"

  event_pattern = jsonencode({
    source      = ["aws.codepipeline"]
    detail-type = ["CodePipeline Pipeline Execution State Change"]
    detail = {
      pipeline = [
        module.carshub_frontend_codepipeline.pipeline_name,
        module.carshub_backend_codepipeline.pipeline_name
      ]
      state = ["FAILED"]
    }
  })
}

resource "aws_cloudwatch_event_target" "codepipeline_failures_sns" {
  rule      = aws_cloudwatch_event_rule.codepipeline_failures.name
  target_id = "SendPipelineFailureToSNS"
  arn       = module.carshub_infra_alarm_notifications.topic_arn
}

resource "aws_cloudwatch_event_rule" "codedeploy_failures" {
  name        = "carshub-codedeploy-failure-rule"
  description = "Alert via SNS whenever a CodeDeploy ECS Blue/Green deployment fails or stops"

  event_pattern = jsonencode({
    source      = ["aws.codedeploy"]
    detail-type = ["CodeDeploy Deployment State-change Notification"]
    detail = {
      application = [
        module.carshub_codedeploy_frontend.app_name,
        module.carshub_codedeploy_backend.app_name
      ]
      state = ["FAILURE", "STOP"]
    }
  })
}

resource "aws_cloudwatch_event_target" "codedeploy_failures_sns" {
  rule      = aws_cloudwatch_event_rule.codedeploy_failures.name
  target_id = "SendDeploymentFailureToSNS"
  arn       = module.carshub_infra_alarm_notifications.topic_arn
}


resource "aws_cloudwatch_event_rule" "codedeploy_failures" {
  name        = "carshub-codedeploy-failure-rule"
  description = "Alert via SNS whenever a CodeDeploy ECS Blue/Green deployment fails or stops"

  event_pattern = jsonencode({
    source      = ["aws.codedeploy"]
    detail-type = ["CodeDeploy Deployment State-change Notification"]
    detail = {
      application = [
        module.carshub_codedeploy_frontend.app_name,
        module.carshub_codedeploy_backend.app_name
      ]
      state = ["FAILURE", "STOP"]
    }
  })
}

resource "aws_cloudwatch_event_target" "codedeploy_failures_sns" {
  rule      = aws_cloudwatch_event_rule.codedeploy_failures.name
  target_id = "SendDeploymentFailureToSNS"
  arn       = module.carshub_infra_alarm_notifications.topic_arn
}