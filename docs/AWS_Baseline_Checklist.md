# AWS Baseline Infrastructure Security Checklist

This document details the baseline security controls applied to provision AWS infrastructure using Terraform.

## Infrastructure Security Controls

### 1. Networking & Perimeter Defense
* **VPC Isolation**: The application and database layers are isolated inside a dedicated VPC (`10.0.0.0/16`) to segment traffic away from default/shared subnets.
* **Restricted Security Groups**:
  - Ingress: HTTP (80) and HTTPS (443) are open to the internet to serve users.
  - SSH (22) is parameterized. Instead of broad open access, it should be restricted to administrative IPs (e.g. `203.0.113.50/32`) via the `allowed_ssh_cidr` variable.
  - Egress: Restricted outbound access to port-specific destinations (package repositories, Docker registry, AWS API endpoints).

### 2. Access Management (IAM Least Privilege)
* **Dedicated EC2 IAM Role**: Instead of applying broad administrator policies or using long-lived AWS Access Keys inside the server, the instance utilizes an **IAM Instance Profile**.
* **Permissions Granularity**:
  - Authorized only to read the specific Flask Secret Manager ARN: `aws_secretsmanager_secret.app_secrets.arn`.
  - Authorized to write logs to CloudWatch logs group (`logs:CreateLogGroup`, `logs:PutLogEvents`).
  - Standard Systems Manager Access (`AmazonSSMManagedInstanceCore`) to enable secure command execution and patch tracking.

### 3. Instance Protection & Hardening
* **IMDSv2 Enforced**: Instance Metadata Service Version 2 is explicitly enforced (`http_tokens = "required"`). This prevents metadata disclosure attacks (such as SSRF exploits that attempt to grab instance credentials).
* **EBS Volume Encryption**: The root EBS volume is configured as a `gp3` high-performance volume and encrypted with default KMS keys (`encrypted = true`) to protect data at rest.

### 4. Secrets Management
* **No Hardcoded Values**: Application configuration details (like `FLASK_SECRET_KEY` and passwords) are stored within **AWS Secrets Manager**.
* **Dynamic Retrieval**: The EC2 instance retrieves these credentials at runtime, meaning zero plaintext secrets are committed to the code or Terraform state files.

---

## AWS Hardening Audit Checklist

| Hardening Item | Terraform Resource | Status / Rationale |
|----------------|-------------------|-------------------|
| Enforce IMDSv2 | `aws_instance.web_server.metadata_options` | [x] Completed (Required, hop-limit=1) |
| EBS Encryption | `aws_instance.web_server.root_block_device` | [x] Completed (gp3, encrypted=true) |
| IAM Role Isolation | `aws_iam_role.ec2_role` | [x] Completed (Access limited to designated logs & secrets) |
| SSM Integration | `aws_iam_role_policy_attachment.ssm_policy` | [x] Completed (Allows passwordless administrative console) |
| Restrict SSH access | `aws_security_group.web_sg.ingress` | [x] Completed (Configured via `allowed_ssh_cidr`) |
| Secrets Rotation Support | `aws_secretsmanager_secret.app_secrets` | [x] Completed (Stored as Secrets Manager resource) |
| Resource Tagging | `provider.default_tags` | [x] Completed (Tagging for compliance, owner, and environment) |
