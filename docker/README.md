# Docker Build Environment

This directory contains the Docker configuration for building GrapheneOS.

## Files

| File | Purpose |
|------|---------|
| `Dockerfile` | Debian Bookworm image with all AOSP build dependencies |
| `docker-build.sh` | Build the Docker image |
| `docker-run.sh` | Run the build container (interactive, full build, module build, or sync) |

## Quick Start

```bash
# Build the image
./docker/docker-build.sh

# Interactive shell
./docker/docker-run.sh

# Full build
./docker/docker-run.sh build

# Sync sources
./docker/docker-run.sh sync

# Build single module
./docker/docker-run.sh module SystemUI
```

## Volume Mounts

The source tree is bind-mounted at `/src` inside the container.
Set `GRAPHENEOS_SRC` to override the default source directory (`~/grapheneos`).

```bash
GRAPHENEOS_SRC=/path/to/source ./docker/docker-run.sh build
```

## ccache

ccache is enabled by default. The cache is stored at `$GRAPHENEOS_SRC/.ccache`
and persists across container runs. Default max size: 50 GB.