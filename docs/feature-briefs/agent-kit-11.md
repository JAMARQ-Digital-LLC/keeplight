# Keeplight: agent kit 11.0.0 (Feature session brief)

Status: carded 2026-12-08 as Next Up item M in `kl-project-state.md`, at the end of the order. Not started.

**Title line:**

```
Keeplight: copy agent kit 11.0.0 and handle Antigravity
```

**Paste as the first message:**

```
Copy jamarq-agent-kit 11.0.0 into Keeplight (Next Up M).

Read first: AGENTS.md, kl-project-state.md (cards C and K), and the kit's CHANGELOG.md on its main from 9.0.0 up, above all the "In the app" lines of 10.0.0 and 11.0.0.

Facts (checked 2026-12-08 from the Mac):
- Keeplight's copy is kit 9: crates/core/src/agent_kit/mod.rs has KIT_VERSION "9", and connect.rs has Assistant::ALL with three values (ClaudeCode, GeminiCli, CodexCli).
- The kit is at 11.0.0 (jamarq-agent-kit cbf5012, tag v11.0.0, PR #39), merged in Atlas's state wave of 2026-12-08 for Atlas Next Up HG. Atlas takes it in 0.59.0.
- 10.0.0 (MAJOR) adds CheckOutcome::NotChecked and CheckOutcome::Unknown(String); a match on CheckOutcome must handle both.
- 10.1.x and 10.2.0 carry the audit fixes card K names (Places::from_env, Redactor, PlanStore::prune, write_atomic, read_check, Server::handle) and the untrusted-text marker for read tools.
- 11.0.0 (MAJOR) adds Assistant::Antigravity (Google's agy: agy mcp add/remove/list) and a probe that proves a connection by asking the server for its tools. The kit says it was checked on a Mac only, against agy 1.5.21. Keeplight runs on Windows (JASON-PC), so agy on Windows is unchecked.
- On 2026-12-08 nothing outside agent_kit/ in Keeplight names Assistant:: (no Connect UI yet; that is card C).

Steps:
1. Copy the kit's Rust module folder at v11.0.0 over crates/core/src/agent_kit/ the way the kit's README says, with its record.
2. Handle NotChecked, Unknown and Antigravity wherever Keeplight matches on CheckOutcome or Assistant. Keep Keeplight's own changes to the kit, if any, and list them.
3. Leave card K's README, CONTRIBUTING and safety-doc updates to K. Say in K's place whether its kit part is now done.
4. If agy is installed on JASON-PC, check that Connect, the check and the probe work there. If not, say it was not checked on Windows.

Done when: KIT_VERSION reads 11.0.0, the build and just verify pass, every match on CheckOutcome and Assistant handles the new values, and the state file records what was and was not checked on Windows.
```
