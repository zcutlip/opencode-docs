# TUI Errata

This document corrects inaccuracies in the official TUI documentation and documents
features present in OpenCode's TUI that are not covered in `tui.md`, `keybinds.md`,
or `config.md`. The TUI is far richer than the docs describe — several major UI
components, environment variables, and persistent settings are entirely absent from
the official documentation.

---

## Correction: Command Palette Keybind

Official docs state: "You can customize various aspects of the TUI view using the
command palette (`ctrl+x h` or `/help`)." (source: `docs/tui.md:388`)

This is incorrect on two counts:

1. **`ctrl+x h`** opens the **help dialog** (`DialogHelp`), not the command palette.
   The help dialog itself tells users: "Press Ctrl+P to see all available actions
   and commands in any context."
   (source: `packages/tui/src/ui/dialog-help.tsx:30`)

2. **`/help`** also opens the help dialog, not the command palette. The slash command
   registration is at `app.tsx:627-631`.
   (source: `packages/tui/src/app.tsx:627-631`)

The actual keybind for the command palette is **`Ctrl+P`** (the `command_list`
keybind). It opens a searchable dialog showing all available actions and commands
across every context.

```bash
# Open command palette
Ctrl+P

# Open help dialog (different from command palette)
Ctrl+X H
# or
/help
```

(source: `packages/tui/src/component/command-palette.tsx:155`,
`packages/tui/src/config/keybind.ts:94-100`)

(searched: tui.md, keybinds.md, config.md — found in tui.md but with wrong keybind)

---

## Undocumented UI Component: Sidebar

The sidebar is a persistent UI panel on the left side of the session view,
completely absent from the official docs. Its toggle keybind is listed in
`keybinds.md` (`sidebar_toggle`: `<leader>b`) but the component itself is not
described.

The sidebar has six tabs, each implemented as an internal TUI plugin:

| Tab | Source |
|-----|--------|
| Context (sessions list) | `packages/tui/src/feature-plugins/sidebar/context.tsx` |
| Files (file tree) | `packages/tui/src/feature-plugins/sidebar/files.tsx` |
| LSP diagnostics | `packages/tui/src/feature-plugins/sidebar/lsp.tsx` |
| MCP servers | `packages/tui/src/feature-plugins/sidebar/mcp.tsx` |
| TODO items | `packages/tui/src/feature-plugins/sidebar/todo.tsx` |
| Footer (status bar) | `packages/tui/src/feature-plugins/sidebar/footer.tsx` |

### Sidebar behavior

- The sidebar has three states: `auto`, `hide`, and manually toggled open
- In `auto` mode it appears automatically when the terminal width exceeds 120
  characters
- It is **hidden in child sessions** (subagent sessions)
- Its width is **fixed at 42 characters** and is not user-configurable
- Toggle with `sidebar_toggle` keybind (default: `<leader>b` / `Ctrl+X B`)

```json
// keybinds.md sidebar_toggle default
"sidebar_toggle": "<leader>b"
```

(source: `packages/tui/src/routes/session/index.tsx:169-177`,
`packages/tui/src/feature-plugins/builtins.ts:17-27`)

(searched: tui.md, keybinds.md, config.md — sidebar_toggle listed as keybind only,
sidebar as component not found)

---

## Undocumented UI Feature: Scrollbar

A persistent scrollbar visibility toggle exists in the TUI session view, with its
keybind listed as `scrollbar_toggle` (default: `none`, meaning no keybind assigned).

```json
// Default in keybinds.md
"scrollbar_toggle": "none"
```

The scrollbar visibility is a persistent setting stored in the key-value store,
with a default of `false` (scrollbar hidden). It persists across TUI restarts.

```typescript
// Default: hidden
const [showScrollbar, setShowScrollbar] = kv.signal("scrollbar_visible", false)
```

To enable it, assign a keybind in `tui.json`:

```json
{
  "$schema": "https://opencode.ai/tui.json",
  "keybinds": {
    "scrollbar_toggle": "<leader>v"
  }
}
```

(source: `packages/tui/src/routes/session/index.tsx:164`,
`docs/keybinds.md:12`)

(searched: tui.md, keybinds.md, config.md — keybind listed but feature not described)

---

## Undocumented Environment Variables

Three environment variables affect TUI behavior and are listed in `cli.md` with
one-line table entries, but are not documented with behavioral detail anywhere
in the official docs.

### `OPENCODE_DISABLE_MOUSE`

Disables mouse capture in the TUI, equivalent to setting `"mouse": false` in
`tui.json`. When set to any truthy value, terminal-native mouse selection and
scrolling behavior is preserved.

```bash
export OPENCODE_DISABLE_MOUSE=1
```

(source: `packages/tui/src/app.tsx:68`,
`packages/core/src/flag/flag.ts:46`)

### `OPENCODE_DISABLE_TERMINAL_TITLE`

Prevents the TUI from dynamically updating the terminal window title. By default,
OpenCode sets the terminal title to "OpenCode" on the home screen and
`"OC | {session title}"` in sessions.

```bash
export OPENCODE_DISABLE_TERMINAL_TITLE=1
```

(source: `packages/tui/src/app.tsx:304`,
`packages/core/src/flag/flag.ts:38`)

### `OPENCODE_EXPERIMENTAL_DISABLE_COPY_ON_SELECT`

Disables automatic copying to clipboard when text is selected in the TUI (via
mouse drag selection). On non-Windows platforms this is disabled by default
(selection does copy). On **Windows** this defaults to `true` (selection does
NOT copy), because Windows Terminal has its own copy-on-select behavior.

```bash
# Disable auto-copy on text selection
export OPENCODE_EXPERIMENTAL_DISABLE_COPY_ON_SELECT=1

# Re-enable it on Windows (it's on by default there)
export OPENCODE_EXPERIMENTAL_DISABLE_COPY_ON_SELECT=0
```

This flag also affects how `Ctrl+C` behaves while a selection is active:
- With the flag enabled: `Ctrl+C` copies the selection and dismisses it
- With the flag disabled: no special handling for selection dismissal

(source: `packages/tui/src/app.tsx:256-264`,
`packages/tui/src/app.tsx:842-849`,
`packages/tui/src/ui/dialog.tsx:165-173`,
`packages/core/src/flag/flag.ts:65-66`)

(searched: tui.md, keybinds.md, config.md — not found in any; cli.md has table entries but lacks behavioral documentation)

---

## Undocumented Feature: Terminal Title Management

The TUI dynamically updates the terminal window title based on the current route.
This is an automatic behavior with no user-facing configuration (aside from
`OPENCODE_DISABLE_TERMINAL_TITLE` to disable it).

| Route | Terminal Title |
|-------|----------------|
| Home | `OpenCode` |
| Session (default title) | `OpenCode` |
| Session (custom title) | `OC &#124; {title}` (truncated to 40 chars) |
| Plugin route | `OC &#124; {plugin id}` |

The title update behavior also respects a persistent KV setting
`terminal_title_enabled` (default `true`), so it can be toggled at runtime without
an environment variable.

(source: `packages/tui/src/app.tsx:300-326`)

(searched: tui.md, keybinds.md, config.md, cli.md — not found in any; needs re-verification against cli.md)

---

## Undocumented Feature: TUI Plugin System

The TUI supports a plugin architecture that is not documented in the official docs.
The `tui.json` config file accepts a `plugin` array and `plugin_enabled` record:

```json
{
  "$schema": "https://opencode.ai/tui.json",
  "plugin": ["@scope/my-tui-plugin"],
  "plugin_enabled": {
    "@scope/my-tui-plugin": true
  }
}
```

### How it works

- Plugins are TypeScript modules that implement the `TuiPlugin` interface from
  `@opencode-ai/plugin/tui`
- They are loaded from `.opencode/plugin/` directories (both global and local)
- Plugin dependencies (npm packages) are auto-installed when the TUI starts
- Plugins can register commands, sidebar panels, themes, and keyboard shortcuts

### Built-in internal plugins

The TUI ships with nine internal plugins that power core UI features:

- `HomeFooter` — Home screen footer
- `HomeTips` — Tips carousel on home screen
- `SidebarContext` — Session list in sidebar
- `SidebarMcp` — MCP server status in sidebar
- `SidebarLsp` — LSP diagnostics in sidebar
- `SidebarTodo` — TODO list in sidebar
- `SidebarFiles` — File tree in sidebar
- `SidebarFooter` — Sidebar status bar
- `PluginManager` — Plugin management UI

(source: `packages/tui/src/config/index.tsx:34-35`,
`packages/tui/src/config/tui.ts:70-76`,
`packages/tui/src/feature-plugins/builtins.ts:17-27`,
`packages/tui/src/plugin/runtime.ts:1-50`)

(searched: tui.md, keybinds.md, config.md — not found in any)

---

## Undocumented Keybinds: Session Pinning and Quick Switching

The TUI supports session pinning and quick switching, with 10 keybinds that are
completely absent from both `keybinds.md` and `tui.md`.

### Session pinning

In the session list dialog (opened with `/sessions` or `<leader>l`), sessions can
be pinned so they stay at the top. Pinned sessions are assigned numbered quick
slots 1-9, displayed in a gutter next to each pinned session.

```json
// Default keybind
"session_pin_toggle": "ctrl+f"
```

Pinned sessions are persisted across TUI restarts in the local key-value store.
(source: `packages/tui/src/config/keybind.ts:106`,
`packages/tui/src/component/dialog-session-list.tsx:165-167, 235`)

### Session quick switching

Pinned sessions are automatically assigned to 9 quick slots. Each slot has its own
keybind for directly switching to that session from anywhere in the TUI:

| Keybind | Action |
|---------|--------|
| `<leader>1` | Switch to session in quick slot 1 |
| `<leader>2` | Switch to session in quick slot 2 |
| `<leader>3` | Switch to session in quick slot 3 |
| `<leader>4` | Switch to session in quick slot 4 |
| `<leader>5` | Switch to session in quick slot 5 |
| `<leader>6` | Switch to session in quick slot 6 |
| `<leader>7` | Switch to session in quick slot 7 |
| `<leader>8` | Switch to session in quick slot 8 |
| `<leader>9` | Switch to session in quick slot 9 |

These are only available when at least one session is pinned. The slot numbers
are shown in the session list dialog next to pinned sessions. If a pinned
session is unpinned, its slot becomes available for reassignment.

(source: `packages/tui/src/config/keybind.ts:107-115`,
`packages/tui/src/component/dialog-session-list.tsx:167`)
(searched: keybinds.md, tui.md, config.md — not found in any)

---

## Undocumented Slash Commands

Four slash commands are absent from the slash commands list in `tui.md`.

### `/timeline`

Jump to specific messages in the conversation timeline.

```bash
/timeline
```

**Keybind:** `ctrl+x g` (session_timeline)

(source: `packages/tui/src/routes/session/index.tsx:445-449`,
`packages/tui/src/feature-plugins/home/tips-view.tsx:140`)

### `/status`

Display system status information including connected MCP servers and their
connection state.

```bash
/status
```

**Keybind:** `ctrl+x s` (status_view)

(source: `packages/tui/src/routes/session/footer.tsx:85`,
`packages/tui/src/feature-plugins/home/tips-view.tsx:142`)

### `/rename`

Rename the current session.

```bash
/rename
```

**Keybind:** `session_rename` (default: `ctrl+r`)

(source: `packages/tui/src/config/keybind.ts:92`,
`packages/tui/src/routes/session/index.tsx:501-504`)
(searched: tui.md — not listed in the commands section)
