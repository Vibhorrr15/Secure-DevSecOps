#!/bin/bash
set -e

# Configuration
APP_DIR="/home/ubuntu/app"
LOG_FILE="$APP_DIR/deployment_history.log"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

echo "========================================="
echo "[$TIMESTAMP] Starting Deployment Process..."
echo "========================================="

# Ensure we are in the correct directory
cd "$APP_DIR"

# 1. Backup the current running tag/configuration if exists
if [ -f current_version.txt ]; then
    PREV_VERSION=$(cat current_version.txt)
    echo "Found previous deployment version: $PREV_VERSION"
    echo "$PREV_VERSION" > backup_version.txt
else
    echo "No previous deployment version file found. Storing current version as backup."
    echo "none" > backup_version.txt
fi

# 2. Update current version text file
NEW_VERSION=${COMMIT_SHA:-"latest"}
echo "$NEW_VERSION" > current_version.txt

# 3. Pull/Build Docker containers
echo "Building container images locally..."
docker compose build --no-cache

# 4. Stop and remove old containers
echo "Stopping existing application container..."
docker compose down || true

# 5. Start new containers
echo "Launching new application container stack..."
docker compose up -d

# 6. Verify deployment status using verification script
echo "Running health checks and verification..."
if ./scripts/verify.sh; then
    echo "========================================="
    echo "[$TIMESTAMP] Deployment VERIFIED successfully!"
    echo "========================================="
    echo "[$TIMESTAMP] SUCCESS: Version $NEW_VERSION deployed." >> "$LOG_FILE"
    # Remove backup track since deployment succeeded
    rm -f backup_version.txt
else
    echo "========================================="
    echo "[$TIMESTAMP] WARNING: Health checks FAILED. Initiating Rollback..."
    echo "========================================="
    echo "[$TIMESTAMP] FAILURE: Version $NEW_VERSION failed health checks." >> "$LOG_FILE"
    
    # Run rollback script
    ./scripts/rollback.sh
    exit 1
fi
