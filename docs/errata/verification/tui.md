# Errata Verification Report: TUI

## ✅ Verified Claims

- **Command Palette keybind correction** — Verified. The official `tui.md:388` says "command palette (`ctrl+x h` or `/help`)", but both of these open the help dialog (`DialogHelp`). Source: `dialog-help.tsx:30` shows the help dialog tells users to press the `command_list` keybind for the command palette. The `command_list` keybind is `ctrl+p` (keybinds.md:52). Source `dialog-command.tsx:155` confirms `command_list` triggers the command dialog.

- **Sidebar component is undocumented** — Verified. The sidebar is a significant UI component (6 tabs, 3 states, auto-width behavior, hidden in child sessions) with zero mention in `tui.md`. Source `session/index.tsx:157-177` confirms: `auto`/`hide` modes, 120-char threshold, hidden for `parentID` child sessions, fixed 42-char width. Keybind `sidebar_toggle` is in `keybinds.md:11` but no component description exists.

- **Scrollbar toggle feature is undocumented** — Verified. Source `session/index.tsx:164`: `kv.signal("scrollbar_visible", false)` — persistent setting defaulting to hidden. Keybind `scrollbar_toggle: "none"` is in `keybinds.md:12`, but no feature description in official TUI docs.

- **Terminal Title Management is undocumented** — Verified. Source `app.tsx:300-326`: auto title updates confirmed with route-to-title map (Home="OpenCode", Session default="OpenCode", Session custom="OC | {title}" truncated to 40 chars, Plugin="OC | {plugin id}"). KV setting `terminal_title_enabled` at line 300. Not found in `tui.md`, `keybinds.md`, or `config.md`.

- **TUI Plugin System is undocumented** — Verified. Source `tui-schema.ts:34-35`: `plugin` array and `plugin_enabled` record in TUI config schema. Source `internal.ts:17-27`: nine internal plugins confirmed (HomeFooter, HomeTips, SidebarContext, SidebarMcp, SidebarLsp, SidebarTodo, SidebarFiles, SidebarFooter, PluginManager). Source `runtime.ts`: full plugin loading infrastructure. Source `tui.ts:70-76`: plugin resolution logic. Official docs' plugin section (config.md:655-668) only covers server/runtime plugins, not TUI plugins.

- **Undocumented slash commands `/timeline`, `/status`, `/rename`** — Verified. Source `session/index.tsx:445-449`: `/timeline` command. Source `app.tsx:582-591`: `/status` command. Source `session/index.tsx:433-438`: `/rename` command. These are absent from the commands section of `tui.md` (which only lists: connect, compact, details, editor, exit, export, help, init, models, new, redo, sessions, share, themes, thinking, undo, unshare).

## ⚠️ Partially Correct Claims

- **Three environment variables "not documented anywhere"** — Issue: Incomplete search. The writer searched `tui.md`, `keybinds.md`, `config.md` but did not search `cli.md`, which lists all three:
  - `OPENCODE_DISABLE_MOUSE` (cli.md:572): "Disable mouse capture in the TUI"
  - `OPENCODE_DISABLE_TERMINAL_TITLE` (cli.md:562): "Disable automatic terminal title updates"
  - `OPENCODE_EXPERIMENTAL_DISABLE_COPY_ON_SELECT` (cli.md:590): "Disable copy on select in TUI"

  The errata says: "Three environment variables affect TUI behavior and are not documented anywhere in the official docs."

  Errata says: [quote] "Three environment variables affect TUI behavior and are not documented anywhere in the official docs."
  Docs say: Found in `cli.md` with one-line descriptions in the environment variables table.

  However, the **detailed behavioral descriptions** the errata provides (copy-on-select Ctrl+C interaction, terminal title formatting map, etc.) are NOT in the official docs — the `cli.md` entries are only summary table rows. The search citation format is present: "(searched: tui.md, keybinds.md, config.md — none of these env vars found)" but is incomplete — should have included `cli.md`.

## ❌ Incorrect Claims

*(None identified — all source-backed claims are accurate based on source code verification.)*

## ⚠️ Potential Inferences / Observations

- **Keybind conflict in official docs not flagged** — The official `tui.md:224` assigns `/share` the keybind `ctrl+x s`, while `keybinds.md:14` assigns `status_view` to `<leader>s` (which equals `ctrl+x s`). This means two different features claim the same keybind in the official docs. The errata correctly documents `/status` with `ctrl+x s` but does not flag this conflict. Since this is an inference (the errata doesn't claim the conflict exists), it's not a verification failure, but worth noting.

- **Errata infra: no dedicated TUI discovery JSON** — The `/tmp/opencode-discovery/` directory contains no `tui.json` file. The closest match is `config-schema.json` (shared between server and TUI configs). This means the errata writer had to rely more heavily on source code reading than on structured discovery data, which is valid but explains the thoroughness of source code citations.

## Source Reference Spot-Checks

The errata provides extensive source references. Spot-check results:

| Ref in errata | File exists | Line ±5 | Content matches claim |
|---|---|---|---|
| `dialog-help.tsx:30` | ✅ | ✅ | "Press {command_list} to see all available actions..." |
| `app.tsx:627-631` | ✅ | ✅ | `/help` slash command opens DialogHelp |
| `dialog-command.tsx:155` | ✅ | ✅ | `keybind.match("command_list", evt)` triggers show |
| `session/index.tsx:169-177` | ✅ | ✅ | Sidebar behavior: auto/hide, 120 threshold, parentID check, 42 width |
| `session/index.tsx:164` | ✅ | ✅ | `kv.signal("scrollbar_visible", false)` |
| `app.tsx:68` | ✅ | ✅ | `Flag.OPENCODE_DISABLE_MOUSE` usage |
| `app.tsx:300-326` | ✅ | ✅ | Terminal title route-to-title mapping |
| `flag.ts:46` | ✅ | ✅ | `OPENCODE_DISABLE_MOUSE: truthy("OPENCODE_DISABLE_MOUSE")` |
| `flag.ts:38` | ✅ | ✅ | `OPENCODE_DISABLE_TERMINAL_TITLE: truthy(...)` |
| `flag.ts:65-66` | ✅ | ✅ | `OPENCODE_EXPERIMENTAL_DISABLE_COPY_ON_SELECT` logic (platform check) |
| `app.tsx:256-264` | ✅ | ✅ | Copy-on-select Ctrl+C handling |
| `app.tsx:842-849` | ✅ | ✅ | onMouseDown/onMouseUp copy-on-select behavior |
| `dialog.tsx:165-173` | ✅ | ✅ | Dialog copy-on-select handling |
| `internal.ts:17-27` | ✅ | ✅ | 9 internal plugins confirmed |
| `tui-schema.ts:34-35` | ✅ | ✅ | `plugin` array + `plugin_enabled` record |
| `tui.ts:70-76` | ✅ | ✅ | `resolvePlugins` function |
| `keybind.tsx:94-100` | ✅ | ✅ | `print()` method for keybind display |

All spot-checked references are accurate within ±5 lines and content supports the errata's claims.

## Doc Search Protocol Audit

| Section | Citation format present | Search breadth | Result |
|---|---|---|---|
| Command Palette | ✅ "(searched: tui.md, keybinds.md, config.md — found in tui.md but with wrong keybind)" | Complete (feature claimed to be in docs) | ✅ |
| Sidebar | ✅ "(searched: tui.md, keybinds.md, config.md — ... not found)" | Complete (sidebar content absent from all 3) | ✅ |
| Scrollbar | ✅ "(searched: tui.md, keybinds.md, config.md — keybind listed but feature not described)" | Complete | ✅ |
| Env Vars | ✅ "(searched: tui.md, keybinds.md, config.md — none of these env vars found)" | **⚠️ Incomplete** — `cli.md` documents all 3 env vars with one-line descriptions | ⚠️ FAIL |
| Terminal Title | ✅ "(searched: tui.md, keybinds.md, config.md — not found in any)" | Complete | ✅ |
| TUI Plugin System | ✅ "(searched: tui.md, keybinds.md, config.md — not found in any)" | Complete | ✅ |
| Slash Commands | ✅ "(searched: tui.md — none of these slash commands listed)" | Complete (feature claimed to be absent from tui.md) | ✅ |

The env vars section has an **incomplete search** (checked only 3 of 4 relevant files — missed `cli.md`). This is flagged as a doc search protocol violation per rule 1.2. However, since `cli.md` only provides one-line table descriptions and not the detailed TUI behavioral explanations in the errata, the substantive claim is partially accurate.

## Summary

- ✅ **7 claims verified** as fully correct
- ⚠️ **1 claim partially correct** (env vars: documented in `cli.md` but not in TUI-specific docs; search incomplete)
- ❌ **0 claims incorrect** on factual substance
- **All 5+ source references spot-checked** are accurate
- **1 doc search protocol violation** (env vars: missed `cli.md`)
