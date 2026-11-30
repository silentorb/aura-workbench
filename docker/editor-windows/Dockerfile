# Derives from the workbench engine image (Rust + ALSA), like the imp-lab image.
# scripts/compose and scripts/run-imp-lab-windows-build.sh build engine first
# (ensure_engine_image); the classic builder on the Podman API has no additional_contexts.
ARG BASE_IMAGE=localhost/aura-workbench-engine:local
FROM ${BASE_IMAGE}

# clang/llvm for cargo-xwin (clang-cl + lld-link); ninja for cmake-rs crates.
USER root
RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends \
      clang \
      llvm \
      lld \
      ninja-build \
 && rm -rf /var/lib/apt/lists/*

USER vscode
RUN rustup target add x86_64-pc-windows-msvc \
 && rustup component add llvm-tools-preview \
 && cargo install --locked cargo-xwin \
 && cargo xwin cache xwin

# Bun for Imp Lab frontend builds (same version as imp-lab/docker/Dockerfile).
ARG BUN_VERSION=1.2.19
ENV BUN_INSTALL=/home/vscode/.bun
ENV PATH="${BUN_INSTALL}/bin:${PATH}"
RUN curl -fsSL "https://bun.sh/install" | bash -s "bun-v${BUN_VERSION}" \
 && bun --version

USER root
RUN ln -sf /home/vscode/.bun/bin/bun /usr/local/bin/bun \
 && ln -sf /home/vscode/.bun/bin/bunx /usr/local/bin/bunx
USER vscode
