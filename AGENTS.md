# Aura Workbench — Agent Instructions

`aura-workbench` is the primary Aura development workspace. It owns `docker/` (the agent image and the inner Compose stack), the helper `scripts/`, and these docs. Engine product code and editor UI code live in the sibling repos below. Follow the nearest repo's `AGENTS.md` and `docs/` when working in it.

Aura's editor UI is **aura-editor**: Imp Lab extensions (a UI library) plus the Aura pack configuration, run inside Imp Lab. Imp Lab stays domain-neutral, so audio-specific UI goes in aura-editor.

## Repos

All are siblings of this workbench (`../<repo>` on the host, `/workspaces/<repo>` in the agent container and inner services).

| Repo | Role |
| --- | --- |
| `../aura-engine` | Procedural music engine (Rust); the Aura pack's extension libraries and `lab-pack/` data |
| `../aura-editor` | Aura editor UI as Imp Lab extensions (TypeScript) and the pack configuration |
| `../imp-lab` | Domain-neutral desktop host for Imp graphs and Tome records, with the extension system; owns the `imp-lab` image (`docker/Dockerfile`) |
| `../imp-rs`, `../imp-spec`, `../imp-ts` | Imp (Rust, specs, TypeScript) |
| `../imp-graph-view` | Imp ↔ React Flow converters |
| `../tome-rust-server` | Hosts the `imp_mir` crate (aura-engine path-deps it) |
| `../mir` | Read-only reference: don't edit it |
| `../imp-workbench` | Sibling workbench (reference) |

## Running things

The WSL host runs one container, the **agent container** (`scripts/agent`, rootless Podman, image `docker/agent/`). Claude Code, OpenCode, git and every workbench script run in it, with the siblings at `/workspaces/<repo>`. Its own rootless Podman (Podman-in-Podman, no `--privileged`) runs the toolchain services from `docker/compose.yml` via docker-compose v2 on its API socket. `docker` in the agent is podman (podman-docker). Every script works from the host too: it re-execs into the agent container, starting it if needed.

`scripts/run [-C <dir>] <agent|service> <cmd...>` runs a command in the agent itself or in an inner service. It starts the service if it isn't running (it never recreates one) and maps `<dir>` (`-C` works like `git -C`) to `/workspaces/...`.

| Where | Owns | Example |
| --- | --- | --- |
| agent container | Claude Code, OpenCode, git, Podman, docker-compose | `scripts/agent up \| claude \| shell \| exec`, `scripts/run agent <cmd>` |
| `engine` (inner) | Rust + ALSA: aura-engine build/clippy/tests | `scripts/run -C ../aura-engine engine cargo test` |
| `imp-lab` (inner) | Bun + WebKitGTK: Imp Lab, aura-editor, imp-graph-view, pack assembly. Derived from the engine image | `scripts/run -C ../aura-editor imp-lab bun run test` |
| `editor-windows` (inner) | On-demand (profile `windows`) MSVC cross-compile | `scripts/run-imp-lab-windows-build.sh` |

```bash
scripts/compose ps | logs <svc> | config -q
scripts/compose build               # engine first, then imp-lab/editor-windows FROM it
scripts/compose rebuild <svc>       # after Dockerfile changes (build + recreate)
scripts/assemble-aura-pack.sh       # Aura pack -> .aura-pack/ (runs in imp-lab)
scripts/run -C ../imp-lab/apps/tauri imp-lab env IMP_LAB_EXTENSIONS=/workspaces/aura-workbench/.aura-pack/extensions.json bun run tauri dev
scripts/run-imp-lab-windows-build.sh  # imp-lab.exe + Aura pack -> AURA_EDITOR_WIN_OUT
```

Port 1420 (Imp Lab's Vite dev server) goes from `imp-lab` through the agent container to the host's `127.0.0.1`. Inner containers default to `userns=keep-id`, so their uid 1000 is you and files they write to the repos stay yours.

- **Agent Bash reads must not prompt.** Reads under `~/dev` are already allowed, so a read only prompts when the command's paths can't be checked statically. Never `cd`, never put shell variables in paths (`D=/x; cat $D/f`), and don't use `$(...)` or loops in read commands. Don't use anything that runs another command (`xargs`, `find -exec`, `sh -c`, `env`, `timeout`), since those can't be checked as reads. Pipes are fine when every stage is a plain filter (`grep`, `sort`, `uniq`, `wc`, `head`). Use literal absolute paths, one plain read command per call (or the Read tool).
- Ask before running `down`, `scripts/agent recreate`/`stop`, or recreating services: an agent session (maybe this one) runs in the agent container.
- Agent container: `scripts/agent build` then `scripts/agent recreate` after changing `docker/agent/`, and `recreate` after cloning a new sibling so it gets mounted (list: `REPOS` in `scripts/agent`; `mir` is read-only). Volumes (Claude login, inner images) survive.
- `docker/.env` (template `docker/.env.example`) holds sibling path overrides for the inner stack and `AURA_EDITOR_WIN_OUT`, a host dir that `scripts/agent` mounts at `/win-out` for Windows exports (`recreate` after changing it). Exports to flaky `/mnt/*` mounts time out and fall back to `.win-out/`.
- If the engine image picks up heavy deps that imp-lab doesn't need, extract a shared base image instead of deriving imp-lab from engine.

## Plan verification

| Repo | Full verify (via `scripts/run`) |
| --- | --- |
| workbench | `scripts/compose config -q`; `scripts/compose build` when Dockerfiles change; `scripts/agent build` when `docker/agent/` changes |
| `aura-engine` | `engine`: `cargo test` and `cargo clippy` |
| `aura-editor` | `imp-lab`: `bun run test` and `bun run build` (needs sibling imp-lab) |
| `imp-lab` | `engine` or `imp-lab`: `cargo test` and `cargo clippy -- -D warnings`. Desktop app (`imp-lab`): `cd apps/tauri && bun run test && bun run build`, `cargo test -p imp_lab`, `cargo check -p imp_lab`. If the extension contract changed, also verify aura-editor and the aura-engine pack crates |
| `imp-graph-view` | `imp-lab`: `bun run test` (needs sibling imp-ts) |
| `tome-rust-server` | see its `AGENTS.md`. If `imp_mir` changed, also run `cargo test` in aura-engine |
| `imp-rs`, `imp-spec`, `imp-ts` | see each repo's `AGENTS.md` |
| `mir` | none (read-only) |

**Windows editor build gate:** run `scripts/run-imp-lab-windows-build.sh` after full verification and before asking to commit when a change touches any of these:

- aura-editor
- Imp Lab's desktop app
- the Aura pack (aura-editor `pack/`, aura-engine `lab-pack/` and the pack crates, `scripts/assemble-aura-pack.sh`)
- the Windows build path (`docker/editor-windows`, `scripts/*windows-build*.sh`, the `/win-out` mount in `scripts/agent`)

Report the output path and confirm the build succeeded.

## Cross-repo Rust agent docs

Some agent-doc rules apply equally to all the Rust repos here (`aura-engine`, `imp-rs`, `imp-lab`). Apply those across all of them in the same effort:

- Use durable links such as GitHub URLs, or mirrored wording where a reverse dependency would be wrong. For example, Imp must not point at Aura.
- Don't hardcode sibling checkout paths in product-repo docs.

## Commits

Each affected repo gets its own commit. Don't commit until the user asks. `scripts/push` pushes in dependency order.

## Naming

Repos use **kebab-case** (`aura-engine`). Rust crates use **snake_case** (`aura_scheduler`).

## Agent container

`scripts/agent claude` starts a Claude Code session in the agent container (`aura-agent`). Its login, settings and memory live in the `aura-claude-home` volume (`CLAUDE_CONFIG_DIR=/home/vscode/.claude`), apart from the host's `~/.claude` and from silentorb-workbench's agent. The host `~/.gitconfig` is mounted read-only. There are no push credentials, so push with `scripts/push` from the host. For OpenCode with host Ollama, run `scripts/agent recreate --host-loopback` once, copy `docker/agent/opencode.example.json` to `~/.config/opencode/opencode.json`, then run `scripts/agent opencode`.
