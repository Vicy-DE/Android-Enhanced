#!/usr/bin/env bash
# docker-run.sh - Launch the GrapheneOS build container
#
# Usage:
#   ./docker/docker-run.sh              # interactive shell
#   ./docker/docker-run.sh build        # full build
#   ./docker/docker-run.sh sync         # repo sync only
#   ./docker/docker-run.sh module <mod> # build single module
#
# The source tree is bind-mounted from the host.
# Build outputs persist on the host at ~/grapheneos/out/.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE="grapheneos-build:latest"

SRC_DIR="${GRAPHENEOS_SRC:-$HOME/grapheneos}"

if ! docker image inspect "$IMAGE" &>/dev/null; then
    echo "==> Image not found. Building..."
    "$SCRIPT_DIR/docker-build.sh"
fi

CMD="${1:-}"
shift 2>/dev/null || true

case "$CMD" in
    build)
        DOCKER_CMD="source build/envsetup.sh && lunch frankel-userdebug && m -j\$(nproc)"
        echo "==> Starting full build..."
        ;;
    sync)
        DOCKER_CMD="repo sync -c -j\$(nproc) --force-sync --no-clone-bundle --no-tags"
        echo "==> Starting repo sync..."
        ;;
    module)
        MODULE="${1:?Usage: docker-run.sh module <MODULE_NAME>}"
        DOCKER_CMD="source build/envsetup.sh && lunch frankel-userdebug && m $MODULE -j\$(nproc)"
        echo "==> Building module: $MODULE"
        ;;
    "")
        DOCKER_CMD=""
        echo "==> Starting interactive shell..."
        ;;
    *)
        DOCKER_CMD="$CMD $*"
        echo "==> Running custom command..."
        ;;
esac

if [ -n "$DOCKER_CMD" ]; then
    docker run --rm -it \
        --user "$(id -u):$(id -g)" \
        -v "$SRC_DIR:/src" \
        --network host \
        "$IMAGE" \
        -c "git config --global --add safe.directory /src && $DOCKER_CMD"
else
    docker run --rm -it \
        --user "$(id -u):$(id -g)" \
        -v "$SRC_DIR:/src" \
        --network host \
        "$IMAGE"
fi