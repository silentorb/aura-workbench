#!/usr/bin/env bash
# Build Imp Lab for Windows via the on-demand editor-windows service.
# Writes a portable imp-lab.exe plus the Aura pack to AURA_EDITOR_WIN_OUT (a host dir in
# docker/.env, mounted by scripts/agent; see docker/.env.example), else .win-out/.
# Requires WebView2 on the Windows host (Edge).
# Runs in the agent container; from the host it re-execs itself there.
set -euo pipefail
# shellcheck source=lib/paths.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/paths.sh"
in_agent "$0" "$@"

mkdir -p "$WORKBENCH_ROOT/.win-out"
compose=(docker-compose -p "$COMPOSE_PROJECT" -f "$COMPOSE_FILE")

ensure_engine_image
echo "Building editor-windows image (cargo-xwin / MSVC + Bun)..."
"${compose[@]}" build editor-windows

echo "Running Imp Lab Windows cross-compile..."
"${compose[@]}" run --rm --no-deps -T editor-windows \
  bash /workspaces/aura-workbench/scripts/build-imp-lab-windows.sh

# Verifying a flaky host mount (e.g. /mnt/e) can hang; bound the check.
VERIFY_TIMEOUT_SECS="${AURA_EDITOR_WIN_VERIFY_TIMEOUT_SECS:-30}"
if ! timeout "$VERIFY_TIMEOUT_SECS" "${compose[@]}" run --rm --no-deps -T --entrypoint ls editor-windows \
  -l --full-time /out/imp-lab.exe; then
  echo "warning: could not list /out/imp-lab.exe within ${VERIFY_TIMEOUT_SECS}s" >&2
  echo "warning: build may have written a fallback under the workbench .win-out" >&2
fi
