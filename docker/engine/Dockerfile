# Engine toolchain (Rust + ALSA), an inner service under the agent container
# (docker/compose.yml). Base image of imp-lab and editor-windows. The devcontainers base
# provides user vscode (uid 1000 = you under the nested keep-id userns).
FROM mcr.microsoft.com/devcontainers/rust:1-bookworm

# System deps for CPAL/ALSA (offline rendering does not need these, but the stack will).
RUN apt-get update -qq \
 && apt-get install -y -qq libasound2-dev pkg-config \
 && rm -rf /var/lib/apt/lists/*
