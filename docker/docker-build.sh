#!/usr/bin/env bash
# docker-build.sh - Build the GrapheneOS Docker image
#
# Usage:
#   ./docker/docker-build.sh
#
# The image is tagged as "grapheneos-build:latest".

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Building GrapheneOS build environment Docker image..."
docker build -t grapheneos-build:latest "$SCRIPT_DIR"
echo "==> Done. Image: grapheneos-build:latest"