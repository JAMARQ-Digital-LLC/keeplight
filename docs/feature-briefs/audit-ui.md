# Fix window UI state races, accessibility, and arg handling

Review findings (verified against `b95434a`) covering the Slint GUI worker loop, `app.slint` controls, and `crates/app/src/main.rs` argument dispatch.

## Findings

1. **Worker loop clears `Ui.busy` and overwrites switches before popping queued commands** (`crates/app/src/gui/mod.rs:55-99`, medium): the loop posts `apply(&ui, v)` before checking for a queued `Command` at line 94, transiently clearing `Ui.busy` and reverting switch state while another command is already waiting.
2. **3-second poll resets `ColorPicker` zone selection** (`crates/app/src/gui/mod.rs:487-491`, medium): `sync()` replaces the entire `DeviceRow` with a freshly built `zone_choices` `ModelRc` on every 3 s poll, resetting the `ColorPicker` `ComboBox` back to index 0 (Whole device) while the user is picking a color.
3. **`DeviceRowView` zone list layout, accessibility, and unused field** (`crates/app/ui/app.slint:320-344`, medium): `zone-list` sits in a non-wrapping `HorizontalLayout` inside a visible-width `ScrollView`, marks zone labels `accessible-role: none`, and leaves `DeviceRow.zones` unused.
4. **Zone passed by name with `""` sentinel** (`crates/app/ui/app.slint:182`, `crates/app/src/gui/mod.rs:338-340`, low): `ColorPicker` and `Command::SetColor` pass the zone by name string with `""` meaning whole device, breaking devices with empty or duplicate zone names. Pass an optional zone index instead.
5. **`ColorPicker` hex submit and `ColorDot` busy/keyboard gaps** (`crates/app/ui/app.slint:151-169,230-233`, low): `ColorPicker`'s hex `LineEdit` `accepted` handler omits `!Ui.busy && self.text != ""`, and `ColorDot` lacks a `FocusScope`/key handler and ignores `Ui.busy`.
6. **`crates/app/src/main.rs` ignores extra CLI arguments** (`crates/app/src/main.rs:14`, low): matching only `args.first()` silently ignores extra arguments after `--keep`, `--version`, or `--help`.
7. **`run_command` handlers lack unit tests** (`crates/app/src/gui/mod.rs:342,559-577`, low): tests cover `connect_commands` only, leaving `run_command` branches including `Command::AiChanges` and `Command::Install`'s `next_offer` re-check untested.

## Done when

- The GUI worker drains queued commands before clearing `Ui.busy`, and `sync()` preserves the active `ColorPicker` zone selection across polls.
- `DeviceRowView` exposes accessible zone labels without clipping/unused fields, `ColorPicker`/`ColorDot` respect `Ui.busy` and keyboard activation, and zone selection uses an index rather than a name sentinel.
- `crates/app/src/main.rs` rejects unexpected trailing arguments and `run_command` handlers have unit tests.
