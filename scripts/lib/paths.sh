# Source from other scripts: source "$(dirname "${BASH_SOURCE[0]}")/lib/paths.sh"
# Sibling repos live next to this workbench on the host (../<repo>) and at
# /workspaces/<repo> in the agent container (scripts/agent), where every script runs.
WORKBENCH_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONTAINER_ROOT=/workspaces

# True inside the agent container (set by docker/agent/Dockerfile).
in_agent_container() { [[ "${AURA_AGENT:-}" == 1 ]]; }

if in_agent_container; then
  DEV_ROOT="${DEV_ROOT:-${CONTAINER_ROOT}}"
else
  DEV_ROOT="${DEV_ROOT:-$(cd "${WORKBENCH_ROOT}/.." && pwd)}"
fi
COMPOSE_PROJECT="${COMPOSE_PROJECT:-aura-workbench}"
COMPOSE_FILE="${WORKBENCH_ROOT}/docker/compose.yml"
# Base image of imp-lab and editor-windows (see docker/compose.yml).
ENGINE_IMAGE=localhost/aura-workbench-engine:local

AURA_ENGINE="${AURA_ENGINE:-${DEV_ROOT}/aura-engine}"
AURA_EDITOR="${AURA_EDITOR:-${DEV_ROOT}/aura-editor}"
IMP_RS="${IMP_RS:-${DEV_ROOT}/imp-rs}"
IMP_SPEC="${IMP_SPEC:-${DEV_ROOT}/imp-spec}"
IMP_LAB="${IMP_LAB:-${DEV_ROOT}/imp-lab}"
IMP_TS="${IMP_TS:-${DEV_ROOT}/imp-ts}"
IMP_GRAPH_VIEW="${IMP_GRAPH_VIEW:-${DEV_ROOT}/imp-graph-view}"
TOME_RUST_SERVER="${TOME_RUST_SERVER:-${DEV_ROOT}/tome-rust-server}"
MIR="${MIR:-${DEV_ROOT}/mir}"

# Host path -> agent-container path (~/dev/<repo>/x -> /workspaces/<repo>/x); prints
# nothing for paths outside DEV_ROOT.
to_container_path() {
  case "$1/" in
    "$DEV_ROOT"/*) local rel="${1#"$DEV_ROOT"}"; printf '%s\n' "${CONTAINER_ROOT}${rel%/}" ;;
  esac
}

# Every workbench script calls this first: on the host it re-execs the script inside
# the agent container (starting it if needed), keeping the caller's working directory.
#   in_agent "$0" "$@"
in_agent() {
  in_agent_container && return 0
  local self="$1"
  shift
  local workdir
  workdir="$(to_container_path "$PWD")"
  exec "${WORKBENCH_ROOT}/scripts/agent" exec ${workdir:+-w "$workdir"} \
    bash "${CONTAINER_ROOT}/aura-workbench/scripts/$(basename "$self")" "$@"
}

# Agent only: build the engine image if it's missing, so imp-lab / editor-windows can
# build FROM it (the classic builder on the Podman API has no additional_contexts).
ensure_engine_image() {
  podman image exists "$ENGINE_IMAGE" && return 0
  echo "Building the engine base image ($ENGINE_IMAGE)..." >&2
  docker-compose -p "$COMPOSE_PROJECT" -f "$COMPOSE_FILE" build engine
}
