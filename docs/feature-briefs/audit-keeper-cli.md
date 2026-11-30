# Fix keeper shutdown races, log safety, and CLI argument handling

Review findings (verified against `b95434a`) covering keeper process lifecycle, tray/log safety, and `keeplight-cli` argument parsing and output contracts.

## Findings

1. **`keeper_stop::listen` calls `std::process::exit(0)` from a background thread** (`crates/app/src/keeper.rs:46-56,66`, high): exiting directly from the stop-listener thread bypasses synchronization with `keeper::run` (potentially mid-send or holding `SetupLock`) and skips tray icon cleanup; `tray::start` also runs before the early return at line 66. Signal a clean shutdown flag/channel and tear down the tray and lock before exiting.
2. **Sign-in toggle off/on races with `SingleInstance` mutex release** (`crates/app/src/gui/mod.rs:358-364`, high): `Command::SignIn(false)` signals `keeper_stop::request()` without waiting for the running keeper to exit and release its `SingleInstance` mutex, so toggling off and back on quickly can cause the newly spawned keeper to exit 0 on `ERROR_ALREADY_EXISTS`.
3. **CLI `parse()` silently drops unknown short flags and extra positional args** (`crates/cli/src/main.rs:112-132`, high): `parse()` only rejects unknown `--` flags and never checks `words.len()` or rejects extra color arguments on non-`set-color` actions. Validate exact argument counts and reject unrecognized flags.
4. **Non-atomic `keeper.log` rewrite and truncation on read error** (`crates/app/src/platform.rs:21-33`, medium): `append_log` converts any `read_to_string` error into an empty `Vec` and rewrites `keeper.log` in place without file locking or atomic rename, risking log loss under concurrent access or transient read failures.
5. **`set-color all` prints two JSON objects on zero-set error** (`crates/cli/src/main.rs:227`, medium): `run()` prints the `Everything` JSON payload before checking `r.set() == 0` and returning `Err`, causing `main()` to emit a second `ErrorReport` JSON object to stdout.
6. **Raw token pre-scan lets `--request --yes` satisfy the `--yes` gate** (`crates/cli/src/main.rs:87-88,101-109,276`, medium): raw argv is pre-scanned for `--yes` and `--json` before `--request` / `--zone` consume `raw[i + 1]`, so `--request --yes` both captures `"--yes"` as request text and enables `--yes`. Parse flags in a single pass.
7. **Tray notification failure and `NIN_BALLOONHIDE` leave `state.temporary` stuck** (`crates/app/src/tray.rs:225-238,290-300`, low): `show_notice` ignores `Shell_NotifyIconW(NIM_MODIFY)` failures and `window_proc` does not handle `NIN_BALLOONHIDE`, leaving temporary tray state active.
8. **`Command::Plan` hint omits mandatory `--request`** (`crates/cli/src/main.rs:207`, low): printed apply command shows `keeplight-cli apply <id> --yes` without `--request <words>`.
9. **CLI `run()` dispatch has no unit tests** (`crates/cli/src/main.rs:149,291-353`, low): unit tests cover `parse()` only, leaving `scratch::launch`, plan/apply, `set_everything`, and `mcp` dispatch untested.

## Done when

- Keeper stops cooperatively without `process::exit(0)` on a worker thread, cleans up its tray icon, and `Command::SignIn(false)` waits (with a bounded timeout) for the keeper to exit.
- `append_log` locks/writes atomically without truncating on read error, and tray temporary-icon state clears on `NIN_BALLOONHIDE` and `NIM_MODIFY` failure.
- `keeplight-cli` parses flags in a single pass, rejects extra args and unknown short flags, emits at most one JSON object on stdout, includes `--request` in the plan hint, and has tests covering `run()`.
