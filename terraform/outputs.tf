output "vpc_id" {
  description = "The ID of the created VPC."
  value       = aws_vpc.main.id
}

output "subnet_id" {
  description = "The ID of the public subnet."
  value       = aws_subnet.public.id
}

output "security_group_id" {
  description = "The ID of the Security Group."
  value       = aws_security_group.web_sg.id
}

output "ec2_instance_id" {
  description = "The ID of the provisioned EC2 instance."
  value       = aws_instance.web_server.id
}

output "ec2_public_ip" {
  description = "The public IP of the EC2 instance hosting the application."
  value       = aws_instance.web_server.public_ip
}

output "secrets_manager_secret_arn" {
  description = "The ARN of the AWS Secrets Manager Secret."
  value       = aws_secretsmanager_secret.app_secrets.arn
}
