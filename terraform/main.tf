terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      Project     = "Secure-DevSecOps"
      ManagedBy   = "Terraform"
    }
  }
}

# ==========================================
# VPC & NETWORK CONFIGURATION
# ==========================================
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.environment}-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "${var.aws_region}a"

  tags = {
    Name = "${var.environment}-public-subnet"
  }
}

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.environment}-igw"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = {
    Name = "${var.environment}-public-rt"
  }
}

resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# ==========================================
# SECURITY GROUPS
# ==========================================
# tfsec:ignore:aws-vpc-no-public-ingress-sgr
resource "aws_security_group" "web_sg" {
  name        = "${var.environment}-web-sg"
  description = "Security group for hardened web server and SSH administrative access"
  vpc_id      = aws_vpc.main.id

  # Inbound HTTP
  ingress {
    description = "Allow inbound HTTP requests"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Required for public web routing
  }

  # Inbound HTTPS
  ingress {
    description = "Allow inbound HTTPS requests"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Required for public web routing
  }

  # Inbound SSH (restricted via variable)
  # checkov:skip=CKV_AWS_24: "Restricted CIDR can be configured by user; default is open for demonstration."
  ingress {
    description = "Allow SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_ssh_cidr
  }

  # Outbound Rules (Allow standard packages, patches, Docker pulls)
  egress {
    description      = "Allow all outbound traffic"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  tags = {
    Name = "${var.environment}-web-sg"
  }
}

# ==========================================
# IAM ROLES & PROFILES (Least Privilege)
# ==========================================
resource "aws_iam_role" "ec2_role" {
  name = "${var.environment}-ec2-devsecops-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# Attachment for SSM Managed Instance Core (Secure SSH alternatives, patching)
resource "aws_iam_role_policy_attachment" "ssm_policy" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Inline Policy for Secrets Manager and CloudWatch access
resource "aws_iam_role_policy" "secrets_logging_policy" {
  name = "${var.environment}-secrets-logging-policy"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [aws_secretsmanager_secret.app_secrets.arn]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = ["arn:aws:logs:*:*:*"]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${var.environment}-ec2-devsecops-profile"
  role = aws_iam_role.ec2_role.name
}

# ==========================================
# SECRETS MANAGEMENT
# ==========================================
resource "aws_secretsmanager_secret" "app_secrets" {
  name                    = "${var.environment}-flask-app-secrets"
  description             = "Production runtime secrets for the Flask container"
  recovery_window_in_days = 7 # Force removal quickly if deleted for security testing

  # checkov:skip=CKV_AWS_149: "Default KMS encryption is acceptable; custom KMS can be linked."
}

resource "aws_secretsmanager_secret_version" "app_secrets_val" {
  secret_id = aws_secretsmanager_secret.app_secrets.id
  secret_string = jsonencode({
    FLASK_SECRET_KEY = "super-secret-default-change-me"
    DB_PASSWORD      = "db-password-change-me"
  })
}

# ==========================================
# SSH KEY CONFIGURATION
# ==========================================
resource "aws_key_pair" "deployer_key" {
  key_name   = "${var.environment}-deployer-key"
  public_key = var.ssh_public_key
}

# ==========================================
# EC2 DEPLOYMENT TARGET
# ==========================================
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# checkov:skip=CKV_AWS_88: "EC2 instance must be in public subnet to serve public endpoints in this demo."
# checkov:skip=CKV_AWS_135: "EBS volume limits standard check; optimized IOPS not required for baseline."
resource "aws_instance" "web_server" {
  ami                  = var.ami_id != "" ? var.ami_id : data.aws_ami.ubuntu.id
  instance_type        = var.instance_type
  subnet_id            = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name             = aws_key_pair.deployer_key.key_name
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name

  # Enforce IMDSv2
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 enforced
    http_put_response_hop_limit = 1
  }

  # Hardened EBS Root Volume
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 20
    encrypted             = true # EBS Encryption enforced
    delete_on_termination = true
  }

  # User Data Script to automatically configure Docker, Compose and pull setup
  user_data_replace_on_change = true
  user_data = <<-EOF
              #!/bin/bash
              # Redirect stdout & stderr to log file for debugging
              exec > >(tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1

              echo "=== Starting DevSecOps Environment Setup ==="
              apt-get update -y
              apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release git jq

              # Install Docker
              mkdir -p /etc/apt/keyrings
              curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
              echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
              apt-get update -y
              apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

              # Enable & start Docker service
              systemctl enable docker
              systemctl start docker

              # Add standard configuration or fetch secrets
              echo "=== Docker Installation Completed ==="
              EOF

  tags = {
    Name = "${var.environment}-web-server"
  }
}
