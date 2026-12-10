resource "aws_codedeploy_app" "this" {
  compute_platform = "ECS"
  name             = var.app_name
  tags             = var.tags
}

resource "aws_codedeploy_deployment_group" "this" {
  for_each = var.deployment_groups

  app_name               = aws_codedeploy_app.this.name
  deployment_group_name  = each.value.name
  service_role_arn       = var.service_role_arn
  deployment_config_name = each.value.deployment_config_name

  auto_rollback_configuration {
    enabled = true
    events  = length(each.value.alarm_names) > 0 ? ["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM"] : ["DEPLOYMENT_FAILURE"]
  }

  dynamic "alarm_configuration" {
    for_each = length(each.value.alarm_names) > 0 ? [1] : []
    content {
      alarms                    = each.value.alarm_names
      enabled                   = true
      ignore_poll_alarm_failure = false
    }
  }

  blue_green_deployment_config {
    deployment_ready_option {
      action_on_timeout = "CONTINUE_DEPLOYMENT"
    }

    terminate_blue_instances_on_deployment_success {
      action                           = "TERMINATE"
      termination_wait_time_in_minutes = each.value.termination_wait_time_in_minutes
    }
  }

  deployment_style {
    deployment_option = "WITH_TRAFFIC_CONTROL"
    deployment_type   = "BLUE_GREEN"
  }

  ecs_service {
    cluster_name = each.value.ecs_cluster_name
    service_name = each.value.ecs_service_name
  }

  load_balancer_info {
    target_group_pair_info {
      prod_traffic_route {
        listener_arns = each.value.prod_listener_arns
      }

      dynamic "test_traffic_route" {
        for_each = length(each.value.test_listener_arns) > 0 ? [1] : []
        content {
          listener_arns = each.value.test_listener_arns
        }
      }

      target_group {
        name = each.value.blue_target_group_name
      }

      target_group {
        name = each.value.green_target_group_name
      }
    }
  }

  tags = var.tags
}
