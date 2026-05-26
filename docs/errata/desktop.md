# Desktop Errata

The OpenCode Desktop app is an Electron-based desktop wrapper that runs the
OpenCode server as an embedded sidecar. The official documentation covers basic
troubleshooting and WSL integration, but several user-facing features — window
management, native menus, proxy bypass behavior, internationalization, and
internal migration mechanics — are undocumented or described incompletely.

---

## Undocumented: Desktop Settings Storage Architecture

The Desktop app uses `electron-store` for its UI-level settings under
`opencode.settings`. This store is **completely separate** from
`opencode.json` / `opencode.jsonc` — there is zero overlap between desktop UI
settings and CLI/TUI configuration.

The store is lazily instantiated (cannot be created before `app.setPath`) and
contains only three keys:

| Key | Purpose | Type |
|-----|---------|------|
| `tauriMigrated` | Migration flag from legacy Tauri version | `boolean` |
| `defaultServerUrl` | Custom OpenCode server URL for the desktop app | `string` |
| `wslEnabled` | Whether WSL path conversion is active (Windows only) | `boolean` |

There is no import/export, sync, or version control for these settings. They
are non-portable and machine-local.

This means resetting `opencode.settings` (as recommended in the
troubleshooting guide) will only reset these three values. It does **not**
affect session data, auth tokens, agent configs, or any other
`opencode.json`-managed settings.

(source: packages/desktop-electron/src/main/migrate.ts:7)
(searched: ide.md, windows-wsl.md, troubleshooting.md — found only file path mention in troubleshooting.md:156)

---

## Undocumented: Automatic Loopback Proxy Bypass

The Desktop app automatically adds `127.0.0.1`, `localhost`, and `::1` to the
`NO_PROXY` / `no_proxy` environment variables on startup. This ensures the
embedded sidecar server connection always bypasses the system proxy.

```javascript
// Automatically appended at startup
NO_PROXY=localhost,127.0.0.1,::1
```

The official [network docs](/docs/network) tell users to configure proxy bypass
manually:

> ```bash
> export NO_PROXY=localhost,127.0.0.1
> ```
> The TUI communicates with a local HTTP server. You must bypass the proxy for
> this connection to prevent routing loops.

This is accurate for the TUI/CLI, but for the Desktop app the bypass is handled
automatically — users do not need to set `NO_PROXY` manually. The automatic
behavior is also more complete, including IPv6 loopback (`::1`) which the docs
example omits.

(source: packages/desktop-electron/src/main/index.ts:75)
(searched: ide.md, windows-wsl.md, troubleshooting.md, network.md — not found in any desktop-specific docs)

---

## Undocumented: Native Window Management

The Desktop app uses `electron-window-state` to persist window position and
size across restarts. The default window size is **1280×800**.

The titlebar is hidden on both platforms, using different techniques:

- **macOS**: `titleBarStyle: "hidden"` with custom `trafficLightPosition` for
  the window control buttons
- **Windows**: `frame: false` with `titleBarOverlay` whose color adapts to the
  current theme mode (light/dark)

This means the titlebar area is owned by the webview — window controls are
overlaid on the app content. Users interact with the app's own header UI
instead of the native titlebar.

(source: packages/desktop-electron/src/main/windows.ts:1)
(source: packages/desktop-electron/src/main/windows.ts:84)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: Native Menu Bar (macOS)

On macOS, the Desktop app provides a native menu bar with keyboard shortcuts.
This menu is **not** available on Windows or Linux — those platforms use the
in-app UI only.

| Menu Item | Shortcut |
|-----------|----------|
| New Session | <kbd>Shift</kbd>+<kbd>Cmd</kbd>+<kbd>S</kbd> |
| Open Project | <kbd>Cmd</kbd>+<kbd>O</kbd> |
| New Window | <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>N</kbd> |
| Toggle Sidebar | <kbd>Cmd</kbd>+<kbd>B</kbd> |
| Toggle Terminal | <kbd>Ctrl</kbd>+<kbd>`</kbd> |
| Check for Updates | — |
| Reload Webview | — |
| Restart | — |

The troubleshooting docs mention "Reload Webview" as a recovery step (`OpenCode`
menu → **Reload Webview**), but do not document the full menu structure or the
other available keyboard shortcuts.

(source: packages/desktop-electron/src/main/menu.ts:13)
(searched: ide.md, windows-wsl.md, troubleshooting.md — only "Reload Webview" found at troubleshooting.md:43)

---

## Undocumented: Zoom Always Resets to 1

The Desktop app listens for `zoom-changed` events and explicitly resets the zoom
factor to **1** every time it changes. This is intentional, not a bug — there
is no zoom persistence or user-accessible zoom control in the desktop app.

Attempting to zoom (e.g., via trackpad pinch or Ctrl+scroll) will momentarily
change the zoom, but it will immediately snap back to 100%. This prevents the
UI from rendering at any zoom level other than 1×.

(source: packages/desktop-electron/src/main/windows.ts:118)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: Internationalization (15 Languages)

The Desktop app renderer includes localized UI strings in 15 languages:

`pl`, `no`, `ru`, `zht`, `zh`, `ja`, `ko`, `fr`, `en`, `bs`, `es`, `de`, `da`, `br`, `ar`

Language files are located in `src/renderer/i18n/` and include translations for
the desktop UI components. The app detects the system locale at startup and
loads the matching translations.

This is a renderer-level feature — it affects the desktop app's own UI elements,
not the TUI or CLI interfaces which are separately localized.

(source: packages/desktop-electron/src/renderer/index.tsx:9)
(searched: ide.md, windows-wsl.md, troubleshooting.md, config.md — not found in any)

---

## Corrections: Display-Backend IPC Are No-Op Stubs

The troubleshooting docs suggest Wayland vs. X11 behavior can be influenced by
environment variables:

> On Linux, some Wayland setups can cause blank windows or compositor errors.
> - If you're on Wayland and the app is blank/crashing, try launching with
>   `OC_ALLOW_WAYLAND=1`.
> - If that makes things worse, remove it and try launching under an X11 session
>   instead.

The `OC_ALLOW_WAYLAND` flag is real and affects the Electron GPU backend. However,
the `getDisplayBackend` and `setDisplayBackend` IPC handlers — which the renderer
may call to query or switch the display backend — are **no-op stubs** that were
intended for Linux Wayland/X11 runtime switching but were never implemented.

- `getDisplayBackend` always returns `null`
- `setDisplayBackend` ignores all writes

If the renderer attempts to programmatically switch the display backend, it will
silently fail. The only way to change the backend is via `OC_ALLOW_WAYLAND=1`
before launch.

(source: packages/desktop-electron/src/main/ipc.ts:30)
(searched: ide.md, windows-wsl.md, troubleshooting.md — Wayland/X11 found at troubleshooting.md:119-124, but IPC stubs not mentioned)

---

## Undocumented: Tauri-to-Electron Migration

The Desktop app includes a silent migration path from the legacy Tauri-based
build. On first launch, if `opencode.settings` does not contain a
`tauriMigrated` flag, the app copies `.dat` files from the same Application
Support directory (which the Tauri version also wrote to).

After migration, `tauriMigrated` is set to `true` in `opencode.settings`.
This migration runs before any other initialization, including the embedded
sidecar spawn.

Users who never used the Tauri build will never encounter this migration, but
it means the Desktop app shares a data directory with the previous Tauri
version and collides on certain file paths.

(source: packages/desktop-electron/src/main/migrate.ts:9)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Corrections: `opencode.settings` Stores More Than the Server URL

The troubleshooting docs state:

> `opencode.settings` (desktop default server URL)

This is listed only as a server URL store, but the actual schema contains three
distinct keys: `tauriMigrated`, `defaultServerUrl`, and `wslEnabled`. Deleting
this file will also reset the Tauri migration flag (causing re-migration) and
the WSL setting (Windows only).

Users should be aware that resetting the settings file may trigger a re-run of
the Tauri-to-Electron migration and reset WSL path conversion preferences.

(source: packages/desktop-electron/src/main/migrate.ts:7,9)
(searched: ide.md, windows-wsl.md, troubleshooting.md — found at troubleshooting.md:156-157, incomplete)

---

## Corrections: Auto-Updater Behavior Differs Between CLI and Desktop

The official [config docs](/docs/config#autoupdate) state:

> OpenCode will automatically download any new updates when it starts up.

This describes the CLI's `autoupdate` config option, which auto-installs
updates. The Desktop app uses a different update mechanism (`electron-updater`):

1. Downloads the update in the background
2. **Prompts the user** to confirm the restart
3. Does **not** auto-restart — the user must click a confirmation button

This means the Desktop app's update behavior differs from the CLI's: it will
not restart silently, even with `autoupdate: true`. The user-facing behavior
is closer to `autoupdate: "notify"` (which is described in the docs as "don't
want updates but want to be notified").

Additionally, the Desktop app exposes IPC handlers `runUpdater`, `checkUpdate`,
and `installUpdate` that the webview UI uses to trigger update checks manually.

(source: packages/desktop-electron/src/main/menu.ts:3)
(source: packages/desktop-electron/src/main/index.ts:263-265, packages/desktop-electron/src/main/ipc.ts:68-70 — IPC handler registration)
(searched: config.md — general autoupdate docs found at lines 542-551, desktop-specific behavior not mentioned)
