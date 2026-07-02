# Secure Deployment Guide

This guide details the procedures to deploy the Flask application and Nginx reverse proxy to the AWS EC2 environment safely, either manually or via the automated CI/CD pipeline.

## Prerequisites

Before deployment, ensure you have:
1. Provisions of AWS resources using the Terraform configurations.
2. Generated an SSH key pair (e.g. `id_rsa` / `id_rsa.pub`).
3. An active Domain Name (or public IP) pointed to the EC2 host.

---

## 1. Automated CI/CD Deployment (Recommended)

The GitHub Actions pipeline is pre-configured to deploy automatically on a `push` to the `main` branch.

### Setup Instructions:
1. Generate an SSH Private Key:
   ```bash
   ssh-keygen -t rsa -b 4096 -f ./deploy_key -N ""
   ```
2. Feed the public key content (`deploy_key.pub`) into your Terraform `terraform.tfvars` file under `ssh_public_key`.
3. Add the following secrets to your GitHub Repository (**Settings > Secrets and variables > Actions**):
   * `SSH_PRIVATE_KEY`: Content of `./deploy_key`.
   * `AWS_EC2_PUBLIC_IP`: The public IP address output from Terraform (`ec2_public_ip`).
   * `AWS_ACCESS_KEY_ID`: AWS user credentials with Secrets Manager permissions.
   * `AWS_SECRET_ACCESS_KEY`: AWS user secret key.
   * `AWS_DEFAULT_REGION`: `us-east-1` (or your chosen region).

Once credentials are saved, pushing changes to `main` will automatically trigger the build, security tests, and deploy processes.

---

## 2. Manual SSH Deployment

In the event of a CI/CD failure or for debugging purposes, you can deploy manually:

1. **Copy application files to the target EC2 instance**:
   ```bash
   scp -i ~/.ssh/deploy_key -r app/ Dockerfile docker-compose.yml nginx.conf scripts/ ssl/ ubuntu@<EC2_PUBLIC_IP>:~/app/
   ```
2. **SSH into the EC2 instance**:
   ```bash
   ssh -i ~/.ssh/deploy_key ubuntu@<EC2_PUBLIC_IP>
   ```
3. **Execute the deployment commands**:
   ```bash
   cd ~/app
   chmod +x scripts/*.sh
   export APP_VERSION="1.0.0"
   export COMMIT_SHA="manual-deploy"
   ./scripts/deploy.sh
   ```

---

## 3. Configuring SSL Certificates for Nginx

For demonstration, a self-signed certificate is bundled in the `ssl/` folder. For production environments, you must replace these placeholder certificates with valid, CA-signed SSL certificates (e.g. Let's Encrypt / Certbot).

### Replacing with Production Certificates:
1. Obtain certificates from Let's Encrypt:
   ```bash
   sudo apt-get install certbot -y
   sudo certbot certonly --standalone -d yourdomain.com
   ```
2. Copy the resulting certificates into your application's SSL directory:
   ```bash
   cp /etc/letsencrypt/live/yourdomain.com/fullchain.pem ~/app/ssl/nginx.crt
   cp /etc/letsencrypt/live/yourdomain.com/privkey.pem ~/app/ssl/nginx.key
   ```
3. Reload Nginx without downtime:
   ```bash
   docker compose exec nginx nginx -s reload
   ```

---

## 4. Verification and Testing

To verify the deployment status, run the local verification script:
```bash
./scripts/verify.sh
```
Or run an external health check using `curl`:
```bash
curl -ik https://<EC2_PUBLIC_IP>/health
```
Expected output:
```json
HTTP/1.1 200 OK
Content-Type: application/json
...
{
  "status": "healthy",
  "timestamp": 1719921000,
  "uptime": "active"
}
```

---

## 5. Manual Rollback Procedure

If a deployed version experiences unexpected issues in production, you can trigger a rollback manually:

```bash
cd ~/app
# Execute the rollback script which restores the previous container configuration
./scripts/rollback.sh
```
Check the deployment log file `~/app/deployment_history.log` to audit the success/failure history of rollbacks and deployments.
