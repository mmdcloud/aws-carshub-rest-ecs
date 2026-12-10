output "app_name" {
  value = aws_codedeploy_app.this.name
}

output "app_id" {
  value = aws_codedeploy_app.this.id
}

output "deployment_group_names" {
  value = { for k, dg in aws_codedeploy_deployment_group.this : k => dg.deployment_group_name }
}
