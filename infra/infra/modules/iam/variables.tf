variable "role_name" {
  type = string
}
variable "role_description" {
  type    = string
  default = ""
}
variable "assume_role_policy" {
  type = string
}
variable "policy_name" {
  type    = string
  default = ""
}
variable "policy_description" {
  type    = string
  default = ""
}
variable "policy" {
  type    = string
  default = ""
}
variable "managed_policy_arns" {
  description = "List of IAM managed policy ARNs to attach to the role"
  type        = list(string)
  default     = []
}
variable "tags" {
  type    = map(string)
  default = {}
}
