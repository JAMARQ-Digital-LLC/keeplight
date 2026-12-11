<!-- This is Keeplight's Atlas plan: Atlas generates the facts; update this file together with kl-project-state.md. -->
# Atlas Plan

## Now

Keeplight is a Windows app that keeps the lights on your PC set the way you chose, and lets an assistant change them through a connection. It works with OpenRGB. It is installed on JASON-PC, a little ahead of the published release.

### Your next steps

1. At JASON-PC for about 20 minutes: the case-map pass (card B), where you photograph the open case and pin where each light is. This unlocks the effects work.
2. At JASON-PC once more: try OpenRGB 1.1 with Keeplight (card D). It needs one admin prompt.
3. After the next merge, reinstall Keeplight on JASON-PC if you want the newest version. Atlas shows how far behind it is.

### Open decisions

- **Order of work:** you set B, C, D, E in 2026-11-18; the hardening cards (F to K) are added worst-first after them. Default: keep B to E first.
- **Agent kit 11 (M):** moves Keeplight to the newest agent-connection kit. Default: do it after the main build is green on the fleet's tool versions (L).

## Next

Next are the case map, an easy "Connect" button for Claude Code, Gemini CLI and Codex in Settings, OpenRGB 1.1, and then lighting effects such as breathing and rainbow. Behind them are six hardening cards from the November code review (installer and updater, shutdown races, the OpenRGB connection, scratch-mode guards, window fixes, safety docs) and two upkeep cards (a green main build, the kit update).

## Roadmap

After effects, the plan is more of the same: finer control per light, and keeping Keeplight current with OpenRGB.

## Reference

- Keeplight never uses the other OpenRGB library, because its license does not fit.
- Debug and worktree builds are a separate dev app with their own setup folder.
- This plan holds only plain words. Versions, cards, history and the stack are shown from their own sources.
