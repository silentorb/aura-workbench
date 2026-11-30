# Agent container: the one container the WSL host runs (rootless Podman). Claude Code,
# OpenCode, git and every workbench script run here. Its own rootless Podman (nested,
# no --privileged) runs the toolchains from docker/compose.yml: engine (Rust), imp-lab
# (Bun + WebKitGTK), editor-windows (MSVC cross-compile).
# Started by scripts/agent; see AGENTS.md § Running things.
FROM debian:trixie

ENV DEBIAN_FRONTEND=noninteractive

# podman + podman-docker (`docker` → podman for sibling-repo scripts); uidmap, passt,
# fuse-overlayfs, netavark, aardvark-dns, nftables for nested rootless containers.
# git/jq/python3/curl/unzip: workbench + sibling scripts and one-off tooling.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip git jq python3 less procps sudo locales \
      podman podman-docker uidmap passt fuse-overlayfs libcap2-bin \
      netavark aardvark-dns nftables crun catatonit \
 && sed -i 's/^# *en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen \
 && rm -rf /var/lib/apt/lists/* \
 && touch /etc/containers/nodocker \
 && chmod 0755 /usr/bin/newuidmap /usr/bin/newgidmap \
 && setcap cap_setuid=ep /usr/bin/newuidmap && setcap cap_setgid=ep /usr/bin/newgidmap

ENV LANG=en_US.UTF-8

# User vscode (uid 1000 = the host user under --userns=keep-id). Nested rootless Podman
# needs subordinate ids inside the outer namespace: everything except vscode's own uid.
RUN useradd -m -u 1000 -s /bin/bash vscode \
 && echo 'vscode:1:999' > /etc/subuid && echo 'vscode:1001:64535' >> /etc/subuid \
 && cp /etc/subuid /etc/subgid \
 && mkdir -p /workspaces && chown vscode:vscode /workspaces \
 && git config --system --add safe.directory '*'

COPY containers.conf /etc/containers/containers.conf
COPY storage.conf /etc/containers/storage.conf
COPY entrypoint.sh /usr/local/bin/agent-entrypoint

# docker-compose v2 (reference Compose implementation; podman-compose mis-expands
# ${VAR:-default} in `environment:`), driven over the nested Podman's API socket.
# Also the provider for `docker compose` / `podman compose` (containers.conf).
ARG COMPOSE_VERSION=v5.8.1
RUN curl -fsSL -o /usr/local/bin/docker-compose \
      "https://github.com/docker/compose/releases/download/${COMPOSE_VERSION}/docker-compose-linux-x86_64" \
 && chmod 755 /usr/local/bin/docker-compose

USER vscode
ENV HOME=/home/vscode
ENV PATH="/home/vscode/.local/bin:/home/vscode/.opencode/bin:${PATH}"
# Claude config lives in the aura-claude-home volume (CLAUDE_CONFIG_DIR keeps .claude.json there too).
ENV CLAUDE_CONFIG_DIR=/home/vscode/.claude
ENV AURA_AGENT=1
ENV XDG_RUNTIME_DIR=/tmp/xdg-runtime-vscode
ENV DOCKER_HOST=unix:///tmp/xdg-runtime-vscode/podman/podman.sock

RUN curl -fsSL https://claude.ai/install.sh | bash \
 && curl -fsSL https://opencode.ai/install | bash -s -- --no-modify-path

# Pre-create dirs that get volumes so they're owned by vscode, not root.
RUN mkdir -p /home/vscode/.claude \
             /home/vscode/.config/opencode \
             /home/vscode/.local/share/opencode \
             /home/vscode/.local/share/containers \
             /home/vscode/.local/state \
             /home/vscode/.cache

WORKDIR /workspaces/aura-workbench
# catatonit as PID 1 reaps orphans (inner conmon processes reparent to it); the
# entrypoint starts the Podman API socket.
ENTRYPOINT ["/usr/bin/catatonit", "--", "/usr/local/bin/agent-entrypoint"]
CMD ["sleep", "infinity"]
