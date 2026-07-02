#!/bin/bash
set -e

# Directory setting
SCRIPT_DIR="$(dirname "$0")"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUTPUT_DIR="$PROJECT_ROOT/reports"
IMAGE_NAME="secure-flask-app:latest"

mkdir -p "$OUTPUT_DIR"

echo "========================================="
echo "Generating Software Bill of Materials (SBOM)..."
echo "========================================="

# Check if Syft is installed
if ! command -v syft &> /dev/null; then
    echo "Syft is not installed. Installing Syft locally..."
    curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh | sh -s -- -b /tmp/bin
    export PATH="/tmp/bin:$PATH"
fi

# Generate SBOM for source files (CycloneDX JSON and human-readable table formats)
echo "Scanning source directory packages..."
syft dir:"$PROJECT_ROOT" -o cyclonedx-json > "$OUTPUT_DIR/sbom-source.cyclonedx.json"
syft dir:"$PROJECT_ROOT" -o table > "$OUTPUT_DIR/sbom-source.txt"

# Generate SBOM for Docker container if built
if docker image inspect "$IMAGE_NAME" &> /dev/null; then
    echo "Scanning built Docker image packages: $IMAGE_NAME"
    syft "$IMAGE_NAME" -o cyclonedx-json > "$OUTPUT_DIR/sbom-image.cyclonedx.json"
    syft "$IMAGE_NAME" -o table > "$OUTPUT_DIR/sbom-image.txt"
else
    echo "Warning: Docker image '$IMAGE_NAME' not found. Skipping image SBOM scan."
fi

echo "SBOM generated successfully in $OUTPUT_DIR/"
echo "Outputs created:"
echo " - $OUTPUT_DIR/sbom-source.cyclonedx.json"
echo " - $OUTPUT_DIR/sbom-source.txt"
if [ -f "$OUTPUT_DIR/sbom-image.cyclonedx.json" ]; then
    echo " - $OUTPUT_DIR/sbom-image.cyclonedx.json"
    echo " - $OUTPUT_DIR/sbom-image.txt"
fi
echo "========================================="
