# Sync upstream agent-kit fixes and stale safety docs

Review findings (verified against `b95434a`) covering six issues inside the vendored `crates/core/src/agent_kit/` copy (which must be fixed upstream in `jamarq-agent-kit` and re-copied, never patched locally) plus three stale documentation claims.

## Upstream `jamarq-agent-kit` fixes to sync

Do **not** edit `crates/core/src/agent_kit/` directly in Keeplight (`kl-project-state.md` rule: kit files are byte copies from `jamarq-agent-kit` verified by `crates/core/agent-kit.sha256`). Once these land upstream in `jamarq-agent-kit`, re-copy the kit and update `agent-kit.sha256`:

1. **`Redactor::from_env` HOME vs USERPROFILE on Windows** (`crates/core/src/agent_kit/diagnose.rs:124-127`, medium): `.filter(is_absolute)` runs after `.or_else(USERPROFILE)`, so a POSIX-style `HOME` on Windows short-circuits `USERPROFILE` and leaves `home` as `None`.
2. **`Places::from_env` keeps empty/relative `PATH` segments** (`crates/core/src/agent_kit/connect.rs:144`, medium): unfiltered `PATH` segments allow a trailing `;` on Windows to resolve `claude.exe` / `cmd` from CWD.
3. **`PlanStore::prune` deletes in-flight `.tmp` files** (`crates/core/src/agent_kit/plan.rs:375-383`, medium): `prune` deletes any `.tmp` file without an age check when `save_at()` runs, racing with concurrent MCP tool threads.
4. **`write_atomic` uses PID-only temp filenames** (`crates/core/src/agent_kit/mod.rs:58`, medium): `{name}.{pid}.tmp` collides under concurrent intra-process writes to the same path.
5. **`read_check` GeminiCli ignores exit code** (`crates/core/src/agent_kit/connect.rs:389-404`, low): returns `CheckOutcome::NotAdded` whenever no line matches `{name}:`, even when the command exited non-zero.
6. **`Server::handle` coerces non-object JSON-RPC `params`/`arguments`** (`crates/core/src/agent_kit/mcp.rs:351,428`, low): non-object values are coerced to an empty map instead of returning invalid-params.

## Stale safety documentation

7. **`README.md` CLI gate and `keep-dark` mismatch** (`README.md:37,60`, `crates/core/src/agent.rs:732,780`, low): `Engine::apply` and `change_now` gate `Caller::Cli` via `CliPolicy::LikeAi`, but `README.md` still implies CLI writes bypass the AI switch and omits `keep-dark`.
8. **`CONTRIBUTING.md` stale offline/no-admin claim** (`CONTRIBUTING.md:14-15`, `crates/core/src/installer.rs:155,219`, `crates/core/src/update.rs:68-72`, low): states Keeplight connects only to OpenRGB on `127.0.0.1` and needs no admin rights, contradicting Stage 05 HTTPS update checks, OpenRGB/PawnIO downloads, and `runas` elevation.
9. **`deny.toml` stale network comment** (`deny.toml:43-44`, `crates/core/src/update.rs:68-72`, low): comments still claim Keeplight connects only to OpenRGB on `127.0.0.1`.

## Done when

- `README.md`, `CONTRIBUTING.md`, and `deny.toml` accurately describe the CLI gate, HTTPS update/installer downloads, and optional elevation.
- Upstream `jamarq-agent-kit` fixes are synced into `crates/core/src/agent_kit/` with an updated `crates/core/agent-kit.sha256`.
