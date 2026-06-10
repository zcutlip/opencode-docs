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
   (source: `packages/opencode/src/cli/cmd/tui/ui/dialog-help.tsx:30`)

2. **`/help`** also opens the help dialog, not the command palette. The slash command
   registration is at `app.tsx:627-631`.
   (source: `packages/opencode/src/cli/cmd/tui/app.tsx:627-631`)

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

(source: `packages/opencode/src/cli/cmd/tui/component/dialog-command.tsx:155`,
`packages/opencode/src/cli/cmd/tui/context/keybind.tsx:94-100`)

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
| Context (sessions list) | `packages/opencode/src/cli/cmd/tui/feature-plugins/sidebar/context.tsx` |
| Files (file tree) | `packages/opencode/src/cli/cmd/tui/feature-plugins/sidebar/files.tsx` |
| LSP diagnostics | `packages/opencode/src/cli/cmd/tui/feature-plugins/sidebar/lsp.tsx` |
| MCP servers | `packages/opencode/src/cli/cmd/tui/feature-plugins/sidebar/mcp.tsx` |
| TODO items | `packages/opencode/src/cli/cmd/tui/feature-plugins/sidebar/todo.tsx` |
| Footer (status bar) | `packages/opencode/src/cli/cmd/tui/feature-plugins/sidebar/footer.tsx` |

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

(source: `packages/opencode/src/cli/cmd/tui/routes/session/index.tsx:169-177`,
`packages/opencode/src/cli/cmd/tui/plugin/internal.ts:17-27`)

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

(source: `packages/opencode/src/cli/cmd/tui/routes/session/index.tsx:164`,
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

(source: `packages/opencode/src/cli/cmd/tui/app.tsx:68`,
`packages/opencode/src/flag/flag.ts:46`)

### `OPENCODE_DISABLE_TERMINAL_TITLE`

Prevents the TUI from dynamically updating the terminal window title. By default,
OpenCode sets the terminal title to "OpenCode" on the home screen and
`"OC | {session title}"` in sessions.

```bash
export OPENCODE_DISABLE_TERMINAL_TITLE=1
```

(source: `packages/opencode/src/cli/cmd/tui/app.tsx:304`,
`packages/opencode/src/flag/flag.ts:38`)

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

(source: `packages/opencode/src/cli/cmd/tui/app.tsx:256-264`,
`packages/opencode/src/cli/cmd/tui/app.tsx:842-849`,
`packages/opencode/src/cli/cmd/tui/ui/dialog.tsx:165-173`,
`packages/opencode/src/flag/flag.ts:65-66`)

(searched: tui.md, keybinds.md, config.md, cli.md — none of these env vars found; needs re-verification against cli.md)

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

(source: `packages/opencode/src/cli/cmd/tui/app.tsx:300-326`)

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

(source: `packages/opencode/src/cli/cmd/tui/config/tui-schema.ts:34-35`,
`packages/opencode/src/cli/cmd/tui/config/tui.ts:70-76`,
`packages/opencode/src/cli/cmd/tui/plugin/internal.ts:17-27`,
`packages/opencode/src/cli/cmd/tui/plugin/runtime.ts:1-50`)

(searched: tui.md, keybinds.md, config.md — not found in any)

---

## Undocumented Slash Commands

Four slash commands are absent from the slash commands list in `tui.md`.

### `/timeline`

Jump to specific messages in the conversation timeline.

```bash
/timeline
```

**Keybind:** `ctrl+x g` (session_timeline)

(source: `packages/opencode/src/cli/cmd/tui/routes/session/index.tsx:445-449`,
`packages/opencode/src/cli/cmd/tui/feature-plugins/home/tips-view.tsx:140`)

### `/status`

Display system status information including connected MCP servers and their
connection state.

```bash
/status
```

**Keybind:** `ctrl+x s` (status_view)

(source: `packages/opencode/src/cli/cmd/tui/routes/session/footer.tsx:85`,
`packages/opencode/src/cli/cmd/tui/feature-plugins/home/tips-view.tsx:142`)

### `/rename`

Rename the current session.

```bash
/rename
```

**Keybind:** `session_rename` (default: `none` — no default keybind)

(source: `packages/opencode/src/cli/cmd/tui/routes/session/index.tsx:433-438`,
`packages/opencode/src/cli/cmd/tui/feature-plugins/home/tips-view.tsx:150`)

(searched: tui.md — none of these slash commands listed in the commands section)
