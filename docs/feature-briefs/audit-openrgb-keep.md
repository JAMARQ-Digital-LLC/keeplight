# Harden OpenRGB SDK client and keep/restore paths

Review findings (verified against `b95434a`) covering `crates/core/src/sdk/`, `crates/core/src/device.rs`, and `crates/core/src/keep.rs`.

## Findings

1. **Unbounded allocation from wire `mode.colors_min`** (`crates/core/src/keep.rs:180-181`, `crates/core/src/device.rs:408`, medium): `vec![color; count]` allocates directly from the raw `u32` wire value `mode.colors_min as usize` without an upper bound, allowing a corrupted or malformed mode record to trigger OOM abort.
2. **TCP stream reused after `SdkError` and `header.device` ignored** (`crates/core/src/keep.rs:662`, `crates/core/src/sdk/mod.rs:168`, medium): `put_back_all` reuses the same `Client` TCP stream across kept devices after `put_back` returns an `SdkError`, while `Client::receive` ignores `header.device`, so a late or partial reply after timeout can desync or misattribute subsequent devices. Reconnect on error and validate `header.device`.
3. **`stop_keeping` mutates `setup.json` before connecting to OpenRGB** (`crates/core/src/keep.rs:485-487`, medium): removing the device is persisted before `Client::connect(address)?`; if OpenRGB is unreachable, the setup is already mutated and retrying returns `ActionError::NotKept` without handing a Direct-mode device back to Onboard.
4. **`Client::connect` tries only the first resolved `SocketAddr`** (`crates/core/src/sdk/mod.rs:63-68`, medium): `.to_socket_addrs()?.next()` never retries subsequent addresses, so `localhost:<port>` fails when `[::1]` resolves before an IPv4-only `127.0.0.1` OpenRGB server.
5. **Unbounded packet-skip loop in `Client::receive` under `SetupLock`** (`crates/core/src/sdk/mod.rs:159-171`, medium): `receive()` loops indefinitely skipping packets where `header.id != want` using only a per-read `IO_TIMEOUT` with no overall deadline or iteration cap, which can stall callers holding `SetupLock` under continuous notices.
6. **Double DNS resolution TOCTOU between `may_connect` and `TcpStream::connect`** (`crates/core/src/sdk/mod.rs:61-64`, `crates/core/src/scratch.rs:204`, low): resolve once, validate the resolved loopback `SocketAddr`s, and connect to those validated addresses directly.
7. **Unchecked `u16` length truncation in `wire.rs`** (`crates/core/src/sdk/wire.rs:85,92,177`, low): `(text.len() + 1) as u16` and `colors.len() as u16` silently wrap on a 65,535-byte NUL-less string or `>= 65,536` colors while still writing all payload bytes, corrupting packet framing.
8. **`Rgb::from_hex` accepts leading `+` signs** (`crates/core/src/device.rs:118-125`, low): checking length 6 and ASCII before `u8::from_str_radix(..., 16)` accepts strings like `"#+a+b+c"`. Require `is_ascii_hexdigit()` on all 6 bytes.
9. **`Device::zone_color` returns a lit color for a 0-LED zone** (`crates/core/src/device.rs:307-313`, low): for non-`PER_LED` modes, `zone_color` returns `self.lit_color()` without checking `range.is_empty()`.
10. **SDK protocol `< 3` and `MAX_PAYLOAD` test gaps** (`crates/core/src/device.rs:345,350,404,411`, `crates/core/src/sdk/mod.rs:77,137,163`, `crates/core/src/testing.rs:204`, low): `FakeServer` hardcodes protocol 6, leaving protocol `< 1` / `< 3` wire parsing and negotiation untested; neither `next_notice` nor `receive` has a test verifying `header.size > MAX_PAYLOAD` returns `SdkError::Protocol`.

## Done when

- `mode.colors_min` is bounded, `put_back_all` drops/reconnects the client after `SdkError` and checks `header.device`, and `stop_keeping` connects (or handles hand-back failure) before committing removal.
- `Client::connect` resolves once, validates and iterates all resolved loopback `SocketAddr`s, `receive()` enforces an overall deadline/cap, `wire.rs` checks `u16` bounds, `Rgb::from_hex` requires hex digits, and `zone_color` handles empty ranges.
- Unit tests cover `MAX_PAYLOAD` rejection and protocol `< 3` negotiation and parsing.
