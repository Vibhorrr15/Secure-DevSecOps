variable "aws_region" {
  description = "The AWS region to provision resources in."
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "The deployment environment name (e.g., dev, staging, prod)."
  type        = string
  default     = "production"
}

variable "instance_type" {
  description = "The EC2 instance size to deploy."
  type        = string
  default     = "t3.micro"
}

variable "allowed_ssh_cidr" {
  description = "The CIDR block permitted to SSH into the instance."
  type        = list(string)
  default     = ["0.0.0.0/0"] # In production, restrict to specific IP range (e.g., ["203.0.113.50/32"])
}

variable "ssh_public_key" {
  description = "The public SSH key for provisioning key pair access."
  type        = string
  sensitive   = true
}

variable "ami_id" {
  description = "The custom AMI ID. If empty, the latest Ubuntu 22.04 LTS AMI will be auto-selected."
  type        = string
  default     = ""
}
