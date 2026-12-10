variable "app_name" {
  description = "Name of the AWS CodeDeploy ECS application"
  type        = string
}

variable "service_role_arn" {
  description = "IAM role ARN for AWS CodeDeploy"
  type        = string
}

variable "deployment_groups" {
  description = "Map of CodeDeploy ECS Blue/Green deployment groups"
  type = map(object({
    name                             = string
    deployment_config_name           = optional(string, "CodeDeployDefault.ECSAllAtOnce")
    termination_wait_time_in_minutes = optional(number, 5)
    ecs_cluster_name                 = string
    ecs_service_name                 = string
    prod_listener_arns               = list(string)
    test_listener_arns               = optional(list(string), [])
    blue_target_group_name           = string
    green_target_group_name          = string
    alarm_names                      = optional(list(string), [])
  }))
}

variable "tags" {
  description = "Tags for CodeDeploy resources"
  type        = map(string)
  default     = {}
}
