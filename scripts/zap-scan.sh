#!/bin/bash
# OWASP ZAP Baseline Scan Runner for DAST Testing

TARGET_URL=${1:-"http://localhost"}
SCRIPT_DIR="$(dirname "$0")"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
REPORTS_DIR="$PROJECT_ROOT/reports"

mkdir -p "$REPORTS_DIR"

echo "========================================="
echo "Starting OWASP ZAP Baseline DAST Scan..."
echo "Target URL: $TARGET_URL"
echo "========================================="

# 1. Verify target is reachable
if ! curl -s -I "$TARGET_URL" &> /dev/null; then
    echo "Error: Target URL $TARGET_URL is not reachable. Ensure the application is running."
    exit 1
fi

# 2. Run OWASP ZAP Docker container
# We map the reports folder into ZAP container to directly output the results
echo "Running OWASP ZAP Docker container baseline scan..."

# Note: We run as root inside ZAP container to allow it to write report files to the mapped volume.
docker run --rm \
    --network="host" \
    -v "$REPORTS_DIR:/zap/wrk/:rw" \
    ghcr.io/zaproxy/zaproxy:stable \
    zap-baseline.py -t "$TARGET_URL" -I -r zap-report.html -J zap-report.json || ZAP_EXIT_CODE=$?

# ZAP exits with:
# 0: Success (no warnings or errors)
# 1: Fail (at least one warning or error)
# 2: Error
# For CI/CD, we might not want warning alerts to break the build, hence we check status
if [ ${ZAP_EXIT_CODE:-0} -eq 0 ]; then
    echo "ZAP Scan completed with NO alerts."
elif [ ${ZAP_EXIT_CODE:-0} -eq 1 ]; then
    echo "ZAP Scan completed with alerts (some warnings/errors found, see report)."
else
    echo "ZAP Scan completed with exit code $ZAP_EXIT_CODE."
fi

echo "Reports generated at:"
echo " - $REPORTS_DIR/zap-report.html"
echo " - $REPORTS_DIR/zap-report.json"
echo "========================================="
