# Infrastructure Automation Guide (Terraform)

This guide documents the procedures for managing, deploying, and auditing the AWS infrastructure using Terraform.

## Terraform Directory Layout

The infrastructure codebase is organized under the `terraform/` directory:
* `main.tf`: Declarations of providers, VPCs, network routes, security groups, IAM roles, AWS Secrets, and the EC2 instance.
* `variables.tf`: Configuration variable schemas (AWS region, instance type, SSH public key details).
* `outputs.tf`: Exposed metadata endpoints (public IP, resource IDs, Secret Manager ARNs) for the CI/CD integration.
* `terraform.tfvars.example`: Reference configuration template for deployment settings.

---

## 1. Local Development Workflow

Before executing any commands, change to the `terraform/` directory:
```bash
cd terraform/
```

### Step 1: Initialize Terraform
Downloads the required AWS provider plugins and sets up the local state storage backend.
```bash
terraform init
```

### Step 2: Set Variable Values
Copy the template variables file and customize with your parameters:
```bash
cp terraform.tfvars.example terraform.tfvars
```
*Edit `terraform.tfvars` with your text editor. Enforce that `ssh_public_key` contains a valid SSH public key.*

### Step 3: Validate Configurations
Ensures syntactical validity of variables and resource configurations:
```bash
terraform validate
```

### Step 4: Plan Changes
Previews the resources that AWS will provision, modify, or destroy.
```bash
terraform plan -out=tfplan
```

### Step 5: Apply Changes
Deploys the infrastructure to AWS. Only run this if the plan output matches expectations.
```bash
terraform apply tfplan
```

### Step 6: Destroy Infrastructure
Tears down all provisioned resources to prevent unexpected billing.
```bash
terraform destroy
```

---

## 2. Managing State Files & Remote Backends

By default, Terraform stores the environment state locally in `terraform.tfstate`. In production team environments, this state must be shared and protected to prevent write conflicts and secrets exposure.

### Production Best Practice: S3 & DynamoDB Backend
Configure a remote backend inside `main.tf` to store the state file in an encrypted S3 bucket, and lock it using a DynamoDB table:

```hcl
terraform {
  backend "s3" {
    bucket         = "devsecops-prod-tfstate"
    key            = "state/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "devsecops-tfstate-lock"
  }
}
```

---

## 3. IaC Compliance Checks with Checkov

To ensure that no misconfigured security properties enter production, the infrastructure is scanned locally (or via GitHub Actions) using **Checkov**:

### Running Checkov Locally:
1. Install Checkov via pip:
   ```bash
   pip install checkov
   ```
2. Scan the Terraform directory:
   ```bash
   checkov -d terraform/
   ```
3. Exclude specific checks using inline comments if necessary (e.g. if you deliberately expose ports for demos), but document them:
   ```hcl
   # checkov:skip=CKV_AWS_88: "Description of why this control is skipped"
   ```
   All skipped checks in our configurations contain explicit rationale. Ensure new resource definitions comply with our AWS Baseline Checklist.
