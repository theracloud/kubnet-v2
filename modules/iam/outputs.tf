output "student-name" {
  value = aws_iam_user.student.name
}

output "student-password" {
  value = aws_iam_user_login_profile.student-profile.password
  sensitive = true
}

output "instance-profile-name" {
  value = aws_iam_instance_profile.instance-profile.name
  description = "Nom de l'instance profile pour les instances EC2 du student"
}

output "aws_caller_identity_current_account_id" {
  value = data.aws_caller_identity.current.account_id
}



