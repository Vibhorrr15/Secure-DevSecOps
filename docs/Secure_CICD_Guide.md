# Secure CI/CD Pipeline Guide

This guide describes the automated DevSecOps CI/CD pipeline implemented using **GitHub Actions**. The pipeline ensures that every code change is validated for security, vulnerabilities, compliance, and formatting before being pushed to production.

## Pipeline Architecture

The pipeline consists of three sequential jobs containing individual security check gates:

```mermaid
graph TD
    A[Git Push / PR] --> B[Checkout & Init]
    B --> C[Semgrep SAST]
    B --> D[Gitleaks Secrets]
    B --> E[Trivy Dependency]
    B --> F[Checkov IaC]
    C & D & E & F --> G{All Passed?}
    G -->|No| H[Fail Build / Alert]
    G -->|Yes| I[Build Docker Image]
    I --> J[Trivy Image Scan]
    J --> K{Image Clean?}
    K -->|No| H
    K -->|Yes| L[SSH Deploy to EC2]
    L --> M[Health Check / Verify]
    M --> N{Healthy?}
    N -->|No| O[Rollback Script]
    N -->|Yes| P[Deploy Success Log]
```

---

## Security Scan Details

### 1. Static Application Security Testing (SAST) - Semgrep
* **Purpose**: Inspects source files (`app/*.py`) for insecure Python coding patterns (e.g. command injection, hardcoded configs, debug flags).
* **Command**: `semgrep scan --config=auto --error`
* **Severity Threshold**: The pipeline will fail immediately if Semgrep returns any security issues.

### 2. Secret Scan - Gitleaks
* **Purpose**: Prevents hardcoded API tokens, private keys, databases passwords, and credentials from entering git history.
* **Action**: `gitleaks/gitleaks-action@v2`
* **Trigger policy**: Scans both the active workspace and complete git commit history. Fails the build if any secret patterns match.

### 3. Dependency Vulnerability Scan - Trivy FS
* **Purpose**: Audits python libraries declared in `app/requirements.txt` for known Common Vulnerabilities and Exposures (CVEs).
* **Action**: `aquasecurity/trivy-action` (scan-type: `fs`)
* **Threshold**: Fails if any dependency contains a `CRITICAL` vulnerability that could lead to remote execution or compromise.

### 4. Infrastructure-as-Code (IaC) Scan - Checkov
* **Purpose**: Scans Terraform code under `terraform/` for AWS misconfigurations (e.g., unencrypted EBS volumes, open security groups, excessive IAM policies).
* **Action**: `bridgecrewio/checkov-action`
* **Threshold**: Fails if security configurations fail default compliance policies (unless explicitly ignored using suppressed comments).

### 5. Hardened Container Scan - Trivy Image
* **Purpose**: Analyzes the built Docker image layers, operating system packages (Alpine), and runtime files for system level CVEs.
* **Action**: `aquasecurity/trivy-action` (scan-type: `image`)
* **Threshold**: Fails if the image contains any `CRITICAL` OS vulnerabilities.

---

## Secrets Management in GitHub Actions

The pipeline does not contain hardcoded variables. All connection metadata and access credentials must be configured in your GitHub Repository under **Settings > Secrets and variables > Actions**:

| Secret Name | Description | Example Value |
|-------------|-------------|---------------|
| `AWS_ACCESS_KEY_ID` | AWS service account key for provisioning/secrets access | `AKIAIOSFODNN7EXAMPLE` |
| `AWS_SECRET_ACCESS_KEY` | AWS service account secret key | `wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY` |
| `AWS_DEFAULT_REGION` | Target AWS deployment region | `us-east-1` |
| `AWS_EC2_PUBLIC_IP` | Public IP of the target EC2 deployment instance | `54.210.14.88` |
| `SSH_PRIVATE_KEY` | Private SSH key matching the key pair configured in Terraform | `-----BEGIN RSA PRIVATE KEY----- ...` |
| `SLACK_WEBHOOK_URL` | Webhook URL for posting pipeline notifications (Optional) | `https://hooks.slack.com/services/...` |

---

## Failure Response

If any step fails:
1. The pipeline halts execution, preventing subsequent build or deployment stages from executing.
2. An error notification is displayed in the GitHub Actions dashboard.
3. If Slack integration is configured, an alert notification containing the failing commit SHA and build status is pushed to the security operations channel.
