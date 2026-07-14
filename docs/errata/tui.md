# TUI Errata

This document corrects inaccuracies in the official TUI documentation and documents
features present in OpenCode's TUI that are not covered in `tui.md`, `keybinds.md`,
or `config.md`. The TUI is far richer than the docs describe — several major UI
components, environment variables, command palette settings, and slash commands are
entirely absent from the official documentation.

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
- The sidebar state (`"auto"` or `"hide"`) is persistent, stored in the local
  key-value store under the key `sidebar`

```json
// keybinds.md sidebar_toggle default
"sidebar_toggle": "<leader>b"
```

(source: `packages/tui/src/routes/session/index.tsx:249-251, 667-677`,
`packages/tui/src/routes/session/sidebar.tsx:12`,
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

(source: `packages/tui/src/routes/session/index.tsx:258, 728-733`,
`docs/keybinds.md:27`)

(searched: tui.md, keybinds.md, config.md — keybind listed but feature not described)

---

## Undocumented Command Palette Settings

The official docs only mention "username display" as a command palette toggle
(`tui.md:417-422`), but the command palette (`Ctrl+P`) exposes a wide range of
persistent settings across the "System" and "Session" categories. All of these
persist across TUI restarts in the local key-value store.

### System toggles (accessible anywhere)

| Setting | KV Key | Default | Command Palette Name |
|---------|--------|---------|---------------------|
| Terminal title updates | `terminal_title_enabled` | `true` | Enable/Disable terminal title |
| Animations (spinners, etc.) | `animations_enabled` | `true` | Enable/Disable animations |
| File context in prompts | `file_context_enabled` | `true` | Enable/Disable file context |
| Diff word wrapping | `diff_wrap_mode` | `"word"` | Enable/Disable diff wrapping |
| Paste summary (large paste detection) | `paste_summary_enabled` | varies (config-dependent) | Enable/Disable paste summary |
| Session directory filtering | `session_directory_filter_enabled` | `true` | Enable/Disable session directory filtering |
| Auto-approve permissions | (local state) | varies | Enable/Disable auto-approve permissions |

(source: `packages/tui/src/app.tsx:881-954`)

### Session toggles (session view only)

| Setting | Command Palette Name | Default |
|---------|----------------------|---------|
| Sidebar visibility | Hide/Show sidebar | Auto (appears >120 chars) |
| Code concealment | Enable/Disable code concealment | Off |
| Message timestamps | Hide/Show timestamps | Hidden |
| Thinking blocks | Collapse/Expand thinking | Collapsed |
| Tool execution details | Hide/Show tool details | Shown |
| Scrollbar | Toggle session scrollbar | Hidden |
| Generic tool output | Hide/Show generic tool output | Shown |

(source: `packages/tui/src/routes/session/index.tsx:667-744`)

### Username display

Toggle whether your username appears in chat messages. Access through the command
palette: search for "username" or "hide username". The setting persists
automatically across TUI sessions.

(source: `docs/keybinds.md:417-422`,
`packages/tui/src/context/sync.tsx:155`)

(searched: tui.md — only username display mentioned; all other settings undocumented)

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

(source: `packages/tui/src/app.tsx:202`,
`packages/core/src/flag/flag.ts:30`)

### `OPENCODE_DISABLE_TERMINAL_TITLE`

Prevents the TUI from dynamically updating the terminal window title. By default,
OpenCode sets the terminal title to "OpenCode" on the home screen and
`"OC | {session title}"` in sessions.

```bash
export OPENCODE_DISABLE_TERMINAL_TITLE=1
```

(source: `packages/tui/src/app.tsx:454`,
`packages/core/src/flag/flag.ts:26`)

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

(source: `packages/tui/src/app.tsx:426, 445, 1094, 1102`,
`packages/tui/src/ui/dialog.tsx:188, 206, 209, 213`,
`packages/core/src/flag/flag.ts:43-44`)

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
| Session (custom title) | `OC | {title}` (truncated to 40 chars) |
| Plugin route | `OC | {plugin id}` |

The title update behavior also respects a persistent KV setting
`terminal_title_enabled` (default `true`), so it can be toggled at runtime
through the command palette without an environment variable.

(source: `packages/tui/src/app.tsx:447-476, 881-890`)

(searched: tui.md, keybinds.md, config.md, cli.md — not found in any)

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

The following slash commands are absent from the commands list in `tui.md`.

### `/timeline`

Jump to specific messages in the conversation timeline.

```bash
/timeline
```

**Keybind:** `ctrl+x g` (session_timeline)

(source: `packages/tui/src/routes/session/index.tsx:514-530`,
`packages/tui/src/feature-plugins/home/tips-view.tsx:140`)

### `/status`

Display system status information including connected MCP servers and their
connection state. Also shows the current agent and model.

```bash
/status
```

**No default keybind.** Available as a command palette entry and via the
status indicator in the session footer.

(source: `packages/tui/src/app.tsx:764-770`,
`packages/tui/src/routes/session/footer.tsx:85`)

### `/rename`

Rename the current session. Opens a rename dialog.

```bash
/rename
```

**Keybind:** `session_rename` (default: `ctrl+r`)

(source: `packages/tui/src/routes/session/index.tsx:500-508`,
`packages/tui/src/config/keybind.ts:92`)

### `/fork`

Create a new session starting from the current point or a specific message.
Uses the same dialog as the session list.

```bash
/fork
```

**No default keybind.** Listed as `session_fork: "none"` in keybinds.

(source: `packages/tui/src/routes/session/index.tsx:533-540`,
`docs/keybinds.md:36`)

### `/debug`

Open the debug information panel showing internal state, sync status, and
configuration details.

```bash
/debug
```

**No default keybind.**

(source: `packages/tui/src/app.tsx:773-779`)

### `/timestamps`

Toggle message timestamp display in the session. Equivalent to the "Show/Hide
timestamps" command palette entry. Alias: `/toggle-timestamps`.

```bash
/timestamps
```

**No default keybind.**

(source: `packages/tui/src/routes/session/index.tsx:689-700`)

(searched: tui.md — not listed in the commands section)
