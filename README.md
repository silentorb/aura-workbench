# Aura Workbench

Primary development workspace for Aura. Owns the Docker Compose stack and helper scripts. Expects sibling checkouts next to this repo (`../aura-engine`, `../aura-editor`, `../imp-lab`, `../imp-rs`, `../imp-spec`, `../imp-ts`, `../imp-graph-view`, `../tome-rust-server`, `../mir`, `../silentorb-agents`).

## Usage

Work from WSL. The host runs one rootless Podman container, the **agent container**, where Claude Code, git and every workbench script run; its own nested Podman runs the toolchain services. Cursor/VS Code open `aura-workbench.code-workspace` on the host.

```bash
scripts/agent up                         # build the agent image if missing, start it
scripts/agent claude                     # Claude Code session inside it
scripts/run -C ../aura-engine engine cargo test
scripts/run -C ../aura-editor imp-lab bun run test
scripts/assemble-aura-pack.sh            # -> .aura-pack/
scripts/run-imp-lab-windows-build.sh     # -> AURA_EDITOR_WIN_OUT
scripts/compose build                    # rebuild the inner images
```

Inner services:

- **engine**: Rust + ALSA, for the engine build and test suite
- **imp-lab**: Imp Lab desktop host (Bun + WebKitGTK). Its Dockerfile is owned by imp-lab. It also builds and tests aura-editor and assembles the Aura pack
- **editor-windows**: on demand, cross-compiles `imp-lab.exe` plus the Aura pack for Windows

Push from the host with `scripts/push` (the agent container has no push credentials).

## Configuration

`docker/.env` (template `docker/.env.example`) holds sibling path overrides and `AURA_EDITOR_WIN_OUT`. Point that at a Windows-visible path such as `/mnt/e/dev/aura` to run exports from Explorer, then `scripts/agent recreate` so it gets mounted. The Windows host needs **WebView2** (normally present via Edge).

Agent docs: [`AGENTS.md`](./AGENTS.md).

## License

MIT — see sibling product repos. Copyright (c) 2026 Silent Orb.
