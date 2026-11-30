# Harden installer, updater, and packaging

Review findings (verified against `b95434a`) covering the Stage 05 OpenRGB/PawnIO downloader and elevated runner, update-feed URL validation, and Windows Inno Setup / zip packaging scripts.

## Findings

1. **Unqualified `msiexec.exe` in elevated `ShellExecuteExW`** (`crates/core/src/installer.rs:181,219`, high): `command_for` passes bare `"msiexec.exe"` to `ShellExecuteExW` with `lpVerb = "runas"`, unlike `curl()` at `installer.rs:102-105` which resolves `%SystemRoot%\System32\curl.exe`. Resolve `%SystemRoot%\System32\msiexec.exe` explicitly before elevation.
2. **Verify-to-execute TOCTOU window in `installer::run`** (`crates/core/src/installer.rs:189-194`, medium): `verify()` closes the file handle before invoking `elevated::run`, leaving a swap window in the user-writable downloads directory while the UAC prompt is displayed. Keep a share-mode read-only/delete-disallowed handle open across the elevated launch or move the verified file to a locked/protected staging path.
3. **`curl.exe` omits `--disable` (`-q`)** (`crates/core/src/installer.rs:109-129`, medium): `curl_args` does not pass `--disable` as the first argument, allowing a user or environment `.curlrc` / `_curlrc` file to alter TLS verification or output behavior.
4. **Pre-release version strings equated with stable in `installs::compare`** (`crates/core/src/installs.rs:176-183`, medium): non-numeric dot components map through `.parse().unwrap_or(0)`, so `"1.0rc2"` or `"1.0.0-rc1"` compares equal to `"1.0.0"` and `assess()` marks it `Tested`. Reject or order pre-release suffixes below the corresponding release.
5. **Update-feed URL traversal and unvalidated `sha256`** (`crates/core/src/update.rs:29,42`, `crates/app/src/platform.rs:193`, medium): `update::check` only checks `r.url.starts_with(TRUSTED)` without rejecting `..` path segments or backslashes (which browsers normalize after `ShellExecuteW`), and never validates `r.sha256` format. Enforce strict URL path hygiene and validate `sha256` as 64 hex characters.
6. **Installer allows all-users elevation while hardcoding `HKCU` and omitting `runasoriginaluser`** (`packaging/installer.iss:35,66,95,101`, medium): `PrivilegesRequiredOverridesAllowed=dialog` allows elevated all-users installs, but `[Run]` line 66 omits `runasoriginaluser` (launching the app/keeper elevated) and lines 95/101 hardcode `HKEY_CURRENT_USER`. Restrict to per-user or handle elevation consistently.
7. **Unverified size-mismatch and pre-run verify paths** (`crates/core/src/installer.rs:92-94,191,298-350`, low): unit tests do not cover the `size != pinned.size` branch in `verify()` or the pre-execution `verify()` call in `installer::run()`.
8. **`installer::run` leaves mismatched file on disk** (`crates/core/src/installer.rs:8-9,30-31,189-191`, low): returning `InstallError::Mismatch` on `verify()` failure does not delete `path`, contradicting the error message and module docs.
9. **`OpenServiceW` errors collapsed to `Service::NotInstalled`** (`crates/core/src/installs.rs:321-333`, low): `windows_impl::service` maps every `OpenServiceW` error to `Service::NotInstalled` instead of reserving `NotInstalled` for `ERROR_SERVICE_DOES_NOT_EXIST` and surfacing access/other errors distinctly.
10. **Toggling update check off suppresses re-check for 24 hours** (`crates/app/src/gui/mod.rs:67-70`, low): turning off `update_check` clears `update = None` without resetting `last_check`, and `Command::UpdateCheck(true)` does not reset it either.
11. **Undisposed `ZipArchive` handle in `scripts/package.ps1`** (`scripts/package.ps1:67`, low): `[System.IO.Compression.ZipFile]::OpenRead($zip)` is never disposed, leaking the open file handle until GC/process exit.

## Done when

- `msiexec.exe` is resolved via `%SystemRoot%\System32`, `curl_args` passes `--disable` first, the verify-to-run handle/staging window is closed, and `installer::run` deletes mismatched files.
- `installs::compare` handles pre-release suffixes strictly, `OpenServiceW` distinguishes `ERROR_SERVICE_DOES_NOT_EXIST`, and `update::check` rejects traversal/backslashes and validates `sha256`.
- `installer.iss` aligns elevation/registry behavior, `package.ps1` disposes `ZipArchive`, toggling update check resets `last_check`, and unit tests cover the new checks and error paths.
