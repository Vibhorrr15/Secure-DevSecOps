# Secure DevSecOps Pipeline on AWS with Docker and Automated Security Checks

This repository contains a complete, production-grade DevSecOps pipeline built from scratch. It integrates continuous security checks (SAST, Secret Detection, Dependency Auditing, IaC Compliance, and Container Scanning) with a hardened Flask web application running on AWS EC2 behind an Nginx reverse proxy.

---

## 🏛️ Architecture Overview

```
 [ Developer ] ────> Git Push ────> [ GitHub Actions CI/CD Pipeline ]
                                                │
       ┌────────────────────────────────────────┴────────────────────────────────────────┐
       │ (1. Semgrep SAST) ────> (2. Gitleaks Secrets) ────> (3. Trivy Dependency Scan)  │
       │                                                                                 │
       │ (4. Checkov IaC)  ────> (5. Build Docker Image) ────> (6. Trivy Image Scan)      │
       └────────────────────────────────────────┬────────────────────────────────────────┘
                                                │ (Only deploy if Clean)
                                                ▼
                                    [ SSH Remote Deploy ]
                                                │
                                                ▼
                                         [ AWS EC2 Node ]
                              ┌──────────────────────────────────┐
                              │     Docker Compose Runtime       │
                              │  ┌────────────┐   ┌────────────┐ │
                              │  │   Nginx    │──>│ Flask App  │ │
                              │  │ (Port 443) │   │(Port 5000) │ │
                              │  └────────────┘   └────────────┘ │
                              └──────────────────────────────────┘
```

---

## 🛠️ Technology Stack

* **Web Application**: Python Flask, Gunicorn (WSGI)
* **Containers**: Docker, Docker Compose (Alpine base, read-only root FS, dropped capabilities)
* **Reverse Proxy**: Nginx (TLS terminated, custom security headers)
* **Infrastructure as Code**: Terraform (VPC, Security Groups, IAM Roles, Secrets Manager, EC2)
* **CI/CD Orchestrator**: GitHub Actions
* **Security Scanners**:
  * **SAST**: Semgrep
  * **Secret Scanner**: Gitleaks
  * **Dependency Check**: Trivy (Filesystem)
  * **IaC Compliance**: Checkov
  * **Container Scanner**: Trivy (Image)
  * **DAST**: OWASP ZAP (Dynamic Testing)
  * **SBOM**: Syft (Software Bill of Materials)

---

## 📁 Folder Structure

```
Secure-DevSecOps/
├── .github/
│   └── workflows/
│       └── devsecops.yml       # GitHub Actions pipeline workflow
├── app/
│   ├── app.py                  # Sample Flask web application
│   ├── requirements.txt        # Pinned dependencies
│   └── templates/
│       └── index.html          # Modern glassmorphism dashboard UI
├── terraform/
│   ├── main.tf                 # Core AWS resource definitions
│   ├── variables.tf            # Variables configuration
│   ├── outputs.tf              # Outputs definition
│   └── terraform.tfvars.example# Variables assignment template
├── scripts/
│   ├── deploy.sh               # Remote host deployment manager
│   ├── rollback.sh             # Automated rollback script
│   ├── verify.sh               # Endpoint health checker
│   ├── sbom.sh                 # Syft SBOM generator
│   └── zap-scan.sh             # OWASP ZAP baseline scanner
├── docs/
│   ├── Secure_CICD_Guide.md
│   ├── Docker_Hardening_Checklist.md
│   ├── AWS_Baseline_Checklist.md
│   ├── Secure_Deployment_Guide.md
│   └── Infrastructure_Automation_Guide.md
├── reports/                    # Sample tool JSON results
│   ├── semgrep-report.json
│   ├── gitleaks-report.json
│   ├── trivy-image-report.json
│   ├── trivy-vuln-report.json
│   └── checkov-report.json
├── screenshots/                # Deployment run visual proofs
│   └── placeholder.txt
├── Dockerfile                  # Hardened multi-stage builder
├── docker-compose.yml          # Container stack runner
├── nginx.conf                  # Secure TLS Nginx reverse proxy
└── README.md                   # Main documentation
```

---

## 🚀 Getting Started

### 1. Local Setup & Testing
To run the containerized Flask application and Nginx reverse proxy locally:

1. **Verify you have Docker and Docker Compose installed**:
   ```bash
   docker --version
   docker compose version
   ```
2. **Build and start the container stack**:
   ```bash
   docker compose up --build -d
   ```
3. **Verify the running containers**:
   ```bash
   docker compose ps
   ```
4. **Access the application**:
   - HTTP (redirects to HTTPS): `http://localhost`
   - HTTPS (secure dashboard): `https://localhost` (accept self-signed warning in development)
   - Health check API: `https://localhost/health`
   - Version audit API: `https://localhost/version`

---

### 2. Provisioning Infrastructure (AWS)
Using Terraform, provision the baseline EC2, Security Groups, IAM Roles, SSH keys, and Secrets Manager.

1. **Initialize Terraform & variables**:
   ```bash
   cd terraform
   cp terraform.tfvars.example terraform.tfvars
   ```
2. **Assign variables** inside `terraform.tfvars`:
   * Set your target `aws_region`.
   * Set your `ssh_public_key` matching your SSH private deployment key.
3. **Deploy the infrastructure**:
   ```bash
   terraform init
   terraform plan -out=tfplan
   terraform apply tfplan
   ```
4. **Save outputs**: Take note of `ec2_public_ip` and `secrets_manager_secret_arn` for deployment.

---

### 3. CI/CD GitHub Actions Integration
For automated scanning and remote deployments:

1. Follow the [Secure Deployment Guide](docs/Secure_Deployment_Guide.md) to add repository secrets (`SSH_PRIVATE_KEY`, `AWS_EC2_PUBLIC_IP`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`).
2. Push your changes to the `main` branch.
3. Observe the build process executing Semgrep, Gitleaks, Checkov, and Trivy scans.
4. Deployments will only execute if all security validations pass.

---

## 🛡️ Security Scanners Integration Summary

* **Semgrep**: Identifies code vulnerabilities (SQL Injection, XSS, insecure coding habits).
* **Gitleaks**: Audits commits for passwords, AWS keys, database connection strings, and certificates.
* **Trivy (FS & Image)**: Ensures base Linux systems (Alpine) and Python libraries do not contain known CVE risks.
* **Checkov**: Audits Terraform files for compliance violations (e.g., exposing SSH to everyone, lack of logs).
* **OWASP ZAP**: Runs DAST tests on live running applications, scanning for runtime anomalies.

For technical instructions on scanner configuration, refer to the [Secure CI/CD Guide](docs/Secure_CICD_Guide.md).

---

## 🔮 Future Enhancements (Bonus Features)

* **Image Signing (Cosign)**: Sign built images with Cosign to enforce that only verified containers run on AWS.
* **Dynamic Security Scanning (OWASP ZAP)**: Run active ZAP scanner against AWS staging environments before promoting to production.
* **CloudWatch logging agent**: Deploy CloudWatch log shipper container to push logs directly into AWS CloudWatch console.
* **Slack Deployment alerts**: Hook Slack notifications directly into GitHub Actions deploy job.
