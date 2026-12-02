# The fleet's script names (agentic-instructions docs/desktop-app-standard.md,
# section 4), as just recipes. A recipe name can't hold a colon, so the
# standard's `verify:scratch` and `release:check` are `verify-scratch` and
# `release-check` here, as in the other Slint and native apps. Windows only:
# every recipe runs in PowerShell 7.

set windows-shell := ["pwsh", "-NoLogo", "-NoProfile", "-Command"]
set shell := ["pwsh", "-NoLogo", "-NoProfile", "-Command"]

default:
    @just --list

# Everything CI's verify job checks before its smoke test, in scratch.
verify:
    ./scripts/verify.ps1

# The smoke test sets its own throwaway folder, startup entry and fake OpenRGB.
# verify from a clean environment, then the mouse-click smoke test.
verify-scratch:
    ./scripts/verify.ps1 -Fresh
    ./scripts/smoke-mouse-clicks.ps1

# A debug build refuses the real OpenRGB unless KEEPLIGHT_NETWORK=live is set.
# The window as a debug build, which is always the dev app (Keeplight Dev).
dev:
    cargo run -p keeplight

# Release builds of the window and keeplight-cli.exe.
build-desktop:
    cargo build --release --locked -p keeplight -p keeplight-cli

# The portable zip and the Inno Setup installer, as release.yml makes them.
package-desktop:
    ./scripts/package.ps1

# The version agrees in Cargo.toml, every member crate and Cargo.lock.
release-check:
    ./scripts/release-check.ps1
