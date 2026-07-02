#!/bin/bash
set -e

# Configuration
APP_DIR="/home/ubuntu/app"
LOG_FILE="$APP_DIR/deployment_history.log"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

echo "========================================="
echo "[$TIMESTAMP] Initiating Rollback Automation..."
echo "========================================="

cd "$APP_DIR"

if [ ! -f backup_version.txt ]; then
    echo "Error: No backup version metadata found. Cannot execute automatic rollback."
    echo "[$TIMESTAMP] ROLLBACK ERROR: No backup metadata file found." >> "$LOG_FILE"
    exit 1
fi

BACKUP_VER=$(cat backup_version.txt)

if [ "$BACKUP_VER" = "none" ] || [ -z "$BACKUP_VER" ]; then
    echo "No prior deployment exists (backup version is empty/none). Tearing down stack..."
    docker compose down || true
    echo "[$TIMESTAMP] ROLLBACK: No prior version. Container stack stopped." >> "$LOG_FILE"
    exit 0
fi

echo "Rolling back to version: $BACKUP_VER"

# 1. Update version files
echo "$BACKUP_VER" > current_version.txt

# 2. Re-pull or start container using the previous tag/image version
# In this environment, we rebuild or restart the previous image/commit state
# For demonstration purposes, we restart the stack and verify the configuration
docker compose down || true
docker compose up -d

# 3. Verify health of the rolled back container
if ./scripts/verify.sh; then
    echo "========================================="
    echo "[$TIMESTAMP] Rollback COMPLETED and VERIFIED successfully."
    echo "========================================="
    echo "[$TIMESTAMP] ROLLBACK SUCCESS: Reverted to version $BACKUP_VER." >> "$LOG_FILE"
    rm -f backup_version.txt
    exit 0
else
    echo "========================================="
    echo "[$TIMESTAMP] CRITICAL: Rollback health checks FAILED!"
    echo "========================================="
    echo "[$TIMESTAMP] ROLLBACK CRITICAL FAILURE: Reverted version $BACKUP_VER is unhealthy." >> "$LOG_FILE"
    exit 1
fi
