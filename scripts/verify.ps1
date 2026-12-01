# Everything CI's `verify` job checks before its smoke test, as one command
# (`just verify`; agentic-instructions docs/desktop-app-standard.md, section 4).
#
# Scratch-safe by construction: it sets KEEPLIGHT_SCRATCH=1, the network
# offline, secrets in memory and a throwaway data folder in a fresh folder in
# the temp folder. KEEPLIGHT_OPENRGB and KEEPLIGHT_STARTUP_NAME are left as
# they are (unset on CI), so scratch refuses anything that reaches for
# OpenRGB or a startup entry without naming a test one; nothing it runs can
# reach the real lights, the installed app's folder, the real startup entry
# or the network. -Fresh first clears any KEEPLIGHT_* variables this shell
# already had (`just verify-scratch`).
#
#   ./scripts/verify.ps1 [-Fresh]
param([switch]$Fresh)

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

if ($Fresh) {
    Get-ChildItem Env: | Where-Object Name -like 'KEEPLIGHT_*' | ForEach-Object { Remove-Item "Env:$($_.Name)" }
}

$scratch = Join-Path ([IO.Path]::GetTempPath()) "keeplight-verify-$PID"
$env:KEEPLIGHT_SCRATCH = '1'
$env:KEEPLIGHT_NETWORK = 'offline'
$env:KEEPLIGHT_SECRETS = 'memory'
if (-not $env:KEEPLIGHT_DATA_DIR) {
    $data = Join-Path $scratch 'data'
    New-Item -ItemType Directory -Force $data | Out-Null
    $env:KEEPLIGHT_DATA_DIR = $data
}

function Step($name, [scriptblock]$run) {
    "== $name"
    & $run
    if ($LASTEXITCODE) { throw "$name failed (exit $LASTEXITCODE)" }
}

try {
    Step 'Format' { cargo fmt --all -- --check }
    Step 'Clippy' { cargo clippy --workspace --all-targets --locked -- -D warnings }
    Step 'Test' { cargo test --workspace --locked }
    Step 'Release check' { & (Join-Path $PSScriptRoot 'release-check.ps1') }
    Step 'Release build' { cargo build --release --locked -p keeplight -p keeplight-cli }
    # The smoke test's stand-in for OpenRGB.
    Step 'Fake OpenRGB server' { cargo build --release --locked -p keeplight-core --features testing --example fake-openrgb }
} finally {
    Remove-Item -Recurse -Force $scratch -ErrorAction SilentlyContinue
}
"verify passed"
