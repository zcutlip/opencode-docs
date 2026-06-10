# Desktop Errata

The OpenCode Desktop app is an Electron-based desktop wrapper that runs the
OpenCode server as an embedded sidecar. The official documentation covers basic
troubleshooting and WSL integration, but several user-facing features — window
management, native menus, proxy bypass behavior, internationalization, internal
migration mechanics, single-instance enforcement, deep link support, the image
context menu, and the sidecar architecture — are undocumented or described
incompletely.

---

## Undocumented: Desktop Settings Storage Architecture

The Desktop app uses `electron-store` for its UI-level settings under
`opencode.settings`. This store is **completely separate** from
`opencode.json` / `opencode.jsonc` — there is zero overlap between desktop UI
settings and CLI/TUI configuration.

The store is lazily instantiated (cannot be created before `app.setPath`) and
has three key names defined in source:

| Key | Purpose | Type | Status |
|-----|---------|------|--------|
| `tauriMigrated` | Migration flag from legacy Tauri version | `boolean` | **Dead** — never written to store, see "Dead Code: Tauri-to-Electron Migration" below |
| `defaultServerUrl` | Custom OpenCode server URL for the desktop app | `string` | Active — set via IPC from renderer |
| `wslEnabled` | Whether WSL path conversion is active (Windows only) | `boolean` | Active — set via IPC from renderer |

Only `defaultServerUrl` and `wslEnabled` are actively populated at runtime.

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

## Undocumented: Desktop App Single Instance Lock

The Desktop app uses Electron's `app.requestSingleInstanceLock()` to enforce
single-instance behavior. Only one instance of the Desktop app can run at a
time — attempting to launch a second instance will **bring the existing window
to focus** instead of creating a new window.

```javascript
// Second instance behavior:
// - macOS: open-url event triggers focus
// - Other platforms: second-instance event triggers focus
// No new window is created
```

This means keyboard shortcuts or terminal commands that invoke `opencode-desktop`
while an instance is already running will simply focus the existing window.
There is no user-facing way to open a second Desktop window.

If users want multiple OpenCode sessions simultaneously, they must use the
TUI/CLI (`opencode` in the terminal) alongside the Desktop app — or use the
native "New Window" menu item (`Cmd+Shift+N`) which creates a new window in the
**same** app instance.

(source: packages/desktop-electron/src/main/index.ts:78)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: `opencode://` Deep Link Protocol

The Desktop app registers a custom `opencode://` URL protocol handler at
startup. This enables:

- **macOS**: Handled via the `open-url` Electron event — clicking an
  `opencode://` link in a browser or document opens the Desktop app
- **Other platforms**: Handled via the `second-instance` event (since deep
  links on Windows/Linux arrive through the second-instance mechanism)

The deep link handler uses `consumeInitialDeepLinks` to process URLs that were
received before the app finished launching, preventing race conditions where
deep links are lost during startup.

This is a user-facing feature — any application or website can launch into the
OpenCode Desktop app using `opencode://<path>`. For example, a chat application
could link to `opencode://open?project=/path/to/repo` to open a specific
project.

```bash
# Open the Desktop app from a terminal
open "opencode://"  # macOS
start "opencode://" # Windows
xdg-open "opencode://"  # Linux
```

(source: packages/desktop-electron/src/main/index.ts:83)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: Context Menu with Image Save

The Desktop app uses `electron-context-menu` with the `showSaveImageAs` option
enabled. Right-clicking on images in the webview displays a context menu with
a **"Save Image As…"** option.

This is the only custom context menu entry — there is no right-click context
menu for text, links, or other elements (the browser default context menu is
not overridden for those). The feature affects image-rich content like
documentation previews, rendered markdown, and code screenshots.

There is no way to configure or disable this context menu through settings.

(source: packages/desktop-electron/src/main/index.ts:11)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: Sidecar Server Architecture

The Desktop app always spawns an embedded OpenCode server — known as the
**sidecar** — as an in-process child of the Electron main process. This is
the server that handles all session logic, tool execution, and model
interaction.

Key architectural details not documented elsewhere:

1. **Sidecar is always running**: Even when the user configures a
   `defaultServerUrl` to connect to a remote server, the sidecar server
   continues running in the background. It is only terminated when the app
   quits. *(inferred from unconditional `spawnLocalServer()` call in
   `initialize()` — no explicit comment or code branch confirms this
   intent)*
2. **Server lifecycle**: The sidecar is spawned during app initialization
   and killed on `app.quit()`. It is not restartable independently — if the
   sidecar crashes, the entire Desktop app must be restarted.
3. **Proxy bypass**: Because the sidecar listens on `127.0.0.1`, the app
   automatically adds loopback addresses to `NO_PROXY` (documented in the
   Loopback Proxy Bypass section above).

The troubleshooting docs mention the sidecar in passing:

> OpenCode Desktop runs a local OpenCode server (the `opencode-cli` sidecar)
> in the background.

But do not explain that the sidecar persists even when connected to an external
server URL, which can cause confusion when users expect the local server to
stop after configuring a remote connection.

(source: packages/desktop-electron/src/main/index.ts:145-178, packages/desktop-electron/src/main/server.ts)
(searched: ide.md, windows-wsl.md, troubleshooting.md — found brief mention at troubleshooting.md:37, without architecture details)

---

## Undocumented: Internationalization (15 Languages)

The Desktop app renderer includes localized UI strings in 15 languages:

`pl`, `no`, `ru`, `zht`, `zh`, `ja`, `ko`, `fr`, `en`, `bs`, `es`, `de`, `da`, `br`, `ar`

Language files are located in `src/renderer/i18n/` and include translations for
the desktop UI components. The app detects the system locale at startup and
loads the matching translations.

This is a renderer-level feature — it affects the desktop app's own UI elements,
not the TUI or CLI interfaces which are separately localized.

(source: src/renderer/i18n/)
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
may call to query or switch the display backend — are **no-op stubs** (purpose
inferred from context — no source comments explain intent).

- `getDisplayBackend` always returns `null`
- `setDisplayBackend` ignores all writes

If the renderer attempts to programmatically switch the display backend, it will
silently fail. The only way to change the backend is via `OC_ALLOW_WAYLAND=1`
before launch.

(source: packages/desktop-electron/src/main/ipc.ts:30)
(searched: ide.md, windows-wsl.md, troubleshooting.md — Wayland/X11 found at troubleshooting.md:119-124, but IPC stubs not mentioned)

---

## Dead Code: Tauri-to-Electron Migration (`migrate()`)

The Desktop app contains a `migrate()` function in `migrate.ts` that was
written to silently copy `.dat` files from a legacy Tauri-based build into
the Electron app's store. However, this function is **never imported or
invoked** — it is dead code.

What the dead code would have done:

1. Check if `opencode.settings` contains a `tauriMigrated` flag
2. If not set, scan the Tauri Application Support directory (e.g.
   `~/Library/Application Support/ai.opencode.desktop/`) for `.dat` files
3. Copy each `.dat` file's contents into the corresponding `electron-store`,
   without overwriting existing keys
4. Set `tauriMigrated: true` to prevent re-migration

The migration does not run during startup. The `initialize()` function in
`index.ts:140-178` runs `JsonMigration.run()` — a SQLite schema migration,
not a Tauri data migration. The `tauriMigrated` key in `opencode.settings`
will never be set by this code path. Any mention of a Tauri migration being
"run before sidecar spawn" is incorrect — the `index.ts:140` and `index.ts:178`
references cited in earlier versions of this errata referred to the SQLite
migration, not the Tauri migration.

(source: packages/desktop-electron/src/main/migrate.ts:13-91 — full function; grep confirms zero import sites: `from.*migrate` and `migrate(` have no matches outside migrate.ts)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Corrections: `opencode.settings` Stores More Than the Server URL

The troubleshooting docs state:

> `opencode.settings` (desktop default server URL)

This is listed only as a server URL store, but the actual schema contains three
distinct keys: `tauriMigrated`, `defaultServerUrl`, and `wslEnabled`. Deleting
this file will also reset the WSL setting (Windows only).

However, the `tauriMigrated` key is **dead** — the migration function that
reads and writes it (`migrate()` in `migrate.ts`) is never imported or called
anywhere in the desktop-electron package. Deleting the settings file will not
trigger a Tauri migration, because no code path invokes it.

(source: packages/desktop-electron/src/main/migrate.ts:7,9,69 — exported but never imported; confirmed by grep: no `from.*migrate` or `migrate(` references outside migrate.ts)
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
