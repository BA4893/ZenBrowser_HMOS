# Zen Browser 1.28b / Firefox 162.0.2 cross-build host (aarch64-unknown-linux-ohos)
# Build on an x86_64 Linux host with Docker and at least 64 GB RAM / 150 GB free disk.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
WORKDIR /workspace

# Mozilla build dependencies + basic tools. The HarmonyOS NDK is mounted at runtime.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates build-essential git curl wget unzip tar zstd python3 python3-pip \
    python3-venv nodejs npm clang llvm lld pkg-config \
    libasound2-dev libdbus-glib-1-dev libgtk-3-dev libx11-xcb-dev \
    libxt-dev libpulse-dev libxcomposite-dev libxdamage-dev libxrender-dev \
    libxrandr-dev libxss-dev libfontconfig1-dev libfreetype-dev libicu-dev \
    libsqlite3-dev libffi-dev zlib1g-dev \
    nasm yasm cmake ninja-build \
    && rm -rf /var/lib/apt/lists/*

# Rust nightly provides `-Z build-std` / rust-src for the Tier-3 OHOS target.
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain nightly
ENV PATH="/root/.cargo/bin:${PATH}"
RUN rustup component add rust-src

# Mount the OpenHarmony/HarmonyOS SDK root so that its native/ directory is here.
# Example: -v "/path/to/ohos-sdk:/opt/ohos-sdk"
ENV OHOS_NDK_HOME=/opt/ohos-sdk/native
ENV PATH="${OHOS_NDK_HOME}/llvm/bin:${PATH}"

# The initial target config is copied to the source tree at runtime; see README.md.
CMD ["/bin/bash"]
