#!/bin/sh
# Agent container init (under catatonit): start the nested Podman's Docker-compatible API
# socket for docker-compose (docker/compose.yml), then
# run the command (default: sleep infinity).
set -eu
# Podman's per-boot state (runroot /tmp/storage-run-<uid>, and the socket under
# XDG_RUNTIME_DIR) normally lives on a tmpfs that a reboot clears. Here /tmp is the
# container's disk, so it survives `scripts/agent stop`/`up` and WSL reboots, and Podman
# then refuses every command ("current system boot ID differs from cached boot ID").
# Nothing nested is running yet at container start, so clearing it is safe; Podman then
# resets inner containers to stopped. Images and volumes are kept: they live in the
# agent-containers volume, not here.
rm -rf "/tmp/storage-run-$(id -u)" "${XDG_RUNTIME_DIR}"
mkdir -p "${XDG_RUNTIME_DIR}/podman"
chmod 700 "${XDG_RUNTIME_DIR}"
podman system service --time=0 "unix://${XDG_RUNTIME_DIR}/podman/podman.sock" &
exec "$@"
