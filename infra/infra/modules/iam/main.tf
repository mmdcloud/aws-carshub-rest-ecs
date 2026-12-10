# Role
resource "aws_iam_role" "role" {
  name               = var.role_name
  description        = var.role_description
  assume_role_policy = var.assume_role_policy
  tags               = var.tags
}

# Inline Policy (optional when only managed policies are attached)
resource "aws_iam_policy" "policy" {
  count       = var.policy != "" ? 1 : 0
  name        = var.policy_name
  description = var.policy_description
  policy      = var.policy
  tags        = var.tags
}

# Role-Policy Attachment
resource "aws_iam_role_policy_attachment" "role-policy-attachment" {
  count      = var.policy != "" ? 1 : 0
  role       = aws_iam_role.role.name
  policy_arn = aws_iam_policy.policy[0].arn
}

# Managed Policy Attachments
resource "aws_iam_role_policy_attachment" "managed_policies" {
  count      = length(var.managed_policy_arns)
  role       = aws_iam_role.role.name
  policy_arn = var.managed_policy_arns[count.index]
}
