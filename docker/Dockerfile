# GrapheneOS Build Environment - Docker Image
# Debian Trixie with all AOSP build dependencies

FROM debian:trixie-slim

LABEL maintainer="grapheneos-mod"
LABEL description="GrapheneOS AOSP build environment for Pixel 10 (frankel)"

ENV DEBIAN_FRONTEND=noninteractive

# Install AOSP build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    bc \
    bison \
    build-essential \
    ccache \
    flex \
    g++-multilib \
    gcc-multilib \
    git \
    git-lfs \
    gnupg \
    gperf \
    imagemagick \
    libelf-dev \
    lz4 \
    libncurses-dev \
    libssl-dev \
    libxml2 \
    libxml2-utils \
    lzop \
    pngcrush \
    rsync \
    squashfs-tools \
    xsltproc \
    zip \
    unzip \
    zlib1g-dev \
    python3 \
    python3-pip \
    openjdk-21-jdk-headless \
    ca-certificates \
    procps \
    sudo \
    fontconfig \
    openssh-client \
    && rm -rf /var/lib/apt/lists/*

# Install repo tool (Google's repo launcher)
RUN mkdir -p /usr/local/bin \
    && python3 -c "import urllib.request; urllib.request.urlretrieve('https://storage.googleapis.com/git-repo-downloads/repo', '/usr/local/bin/repo')" \
    && chmod a+x /usr/local/bin/repo

# Configure ccache
ENV USE_CCACHE=1
ENV CCACHE_DIR=/src/.ccache
ENV CCACHE_MAXSIZE=50G

# Configure Git (required by repo)
RUN git config --global user.email "build@grapheneos-mod.local" \
    && git config --global user.name "GrapheneOS Build" \
    && git config --global color.ui false \
    && git lfs install

# Create build user (building as root is not recommended by AOSP)
RUN useradd -m -s /bin/bash builder \
    && echo "builder ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/builder

USER builder
WORKDIR /src

# Repo init expects these in the user's git config
RUN git config --global user.email "build@grapheneos-mod.local" \
    && git config --global user.name "GrapheneOS Build" \
    && git config --global color.ui false

# Default entrypoint drops into bash in the source tree
ENTRYPOINT ["/bin/bash"]