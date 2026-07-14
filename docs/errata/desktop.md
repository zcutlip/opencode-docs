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
has four key names defined in source:

| Key | Purpose | Type |
|-----|---------|------|
| `tauriMigrated` | Migration flag from legacy Tauri version | `boolean` |
| `defaultServerUrl` | Custom OpenCode server URL for the desktop app | `string` |
| `wslServers` | WSL server configuration (Windows only) | `object` |
| `pinchZoomEnabled` | Whether pinch-zoom gestures persist the zoom factor | `boolean` |

Only `defaultServerUrl` and `pinchZoomEnabled` are actively populated via IPC
from the renderer. The `tauriMigrated` key is set by the Tauri migration
function (see below). The `wslServers` key is managed by the WSL servers
controller.

There is no import/export, sync, or version control for these settings. They
are non-portable and machine-local.

This means resetting `opencode.settings` (as recommended in the
troubleshooting guide) will only reset these four values. It does **not**
affect session data, auth tokens, agent configs, or any other
`opencode.json`-managed settings.

(source: packages/desktop/src/main/store-keys.ts:1-4)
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
example omits. The bypass is applied **twice**: once during early startup (line
177) and again just before the sidecar is spawned (line 313), ensuring the
proxy bypass is in effect even if environment variables were modified between
the two points.

Additionally, the app appends the Electron `--proxy-bypass-list=<-loopback>`
command-line switch at `index.ts:179`, which tells Electron's network stack
to bypass the proxy for all loopback addresses at the Chromium level.

(source: packages/desktop/src/main/index.ts:83-101)
(source: packages/desktop/src/main/index.ts:313)
(searched: ide.md, windows-wsl.md, troubleshooting.md, network.md — not found in any desktop-specific docs)

---

## Undocumented: Native Window Management

The Desktop app uses `electron-window-state` to persist window position and
size across restarts. The default window size is **1280×800**.

The titlebar is hidden on both platforms, using different techniques:

- **macOS**: `titleBarStyle: "hidden"` with custom `trafficLightPosition` at
  `{ x: 12, y: 14 }` for the window control buttons
- **Windows**: `frame: false` with `titleBarStyle: "hidden"` and
  `titleBarOverlay` whose symbol color adapts to the current theme mode
  (white in dark mode, black in light mode). Overlay height is 40px.

This means the titlebar area is owned by the webview — window controls are
overlaid on the app content. Users interact with the app's own header UI
instead of the native titlebar. On Windows, the renderer can update the
titlebar overlay at runtime via the `set-titlebar` IPC command, passing
a `{ mode: "light" | "dark" }` theme.

In addition to the `electron-store` `.dat` files referenced in the
troubleshooting docs, window position/size state is persisted separately
via `electron-window-state`. This state is stored in the app's userData
directory under a filename like `window-state.json` — clearing `.dat` files
alone will **not** reset window layout.

(source: packages/desktop/src/main/windows.ts:120-182)
(source: packages/desktop/src/main/windows.ts:90-98)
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

The menu is built dynamically from `@opencode-ai/app/desktop-menu` constants,
filtered for macOS visibility. The "Check for Updates" item is enabled only
in packaged builds (disabled in dev builds via the `UPDATER_ENABLED` constant).

The troubleshooting docs mention "Reload Webview" as a recovery step (`OpenCode`
menu → **Reload Webview**), but do not document the full menu structure or the
other available keyboard shortcuts.

(source: packages/desktop/src/main/menu.ts:19-33)
(searched: ide.md, windows-wsl.md, troubleshooting.md — only "Reload Webview" found at troubleshooting.md:43)

---

## Undocumented: Zoom Default Resets to 1, But Pinch Zoom Can Be Enabled

The Desktop app's zoom behavior is managed by the `wireZoom` function. On
every `zoom-changed` event, the behavior depends on the `pinchZoomEnabled`
setting (stored in `opencode.settings`):

- **Default (`pinchZoomEnabled: false`)**: Zoom is always reset to **1**.
  Attempting to zoom (trackpad pinch, Ctrl+scroll, or menu zoom items) will
  momentarily change the zoom, but it will immediately snap back to 100%.
  This prevents the UI from rendering at any zoom level other than 1×.

- **Enabled (`pinchZoomEnabled: true`)**: Pinch-zoom and Ctrl+scroll gestures
  change the zoom factor by ±0.2 per event. Zoom is clamped between 0.2 and
  10. The zoom factor is broadcast to the renderer via the
  `zoom-factor-changed` IPC event.

```javascript
function wireZoom(win: BrowserWindow) {
  pinchZoomEnabled.set(win, getPinchZoomEnabled())
  win.webContents.setZoomFactor(1)
  win.webContents.on("zoom-changed", (event, zoomDirection) => {
    event.preventDefault()
    if (pinchZoomEnabled.get(win)) {
      win.webContents.setZoomFactor(clampZoom(
        win.webContents.getZoomFactor() + (zoomDirection === "in" ? 0.2 : -0.2)))
      updateZoom(win)
      return
    }
    if (win.webContents.getZoomFactor() !== 1) win.webContents.setZoomFactor(1)
    updateZoom(win)
  })
}
```

The `pinchZoomEnabled` setting can be toggled programmatically via
`setPinchZoomEnabled` IPC. When disabled, any non-1 zoom factor is
immediately reset to 1.

The menu also exposes zoom actions (`view.zoomIn`, `view.zoomOut`,
`view.resetZoom`) that call `setZoomFactor` directly with ±0.2 increments,
bypassing the pinch-zoom toggle.

(source: packages/desktop/src/main/windows.ts:391-404)
(source: packages/desktop/src/main/windows.ts:100-108)
(source: packages/desktop/src/main/store-keys.ts:4)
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

(source: packages/desktop/src/main/index.ts:184-187)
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

(source: packages/desktop/src/main/index.ts:240)
(source: packages/desktop/src/main/index.ts:70-74)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: Custom Renderer Protocol `oc://`

The Desktop app registers a custom privileged scheme `oc://` for loading local
renderer files. The protocol is registered with `secure: true`, `standard: true`,
and `supportFetchAPI: true` privileges.

The handler serves files from the renderer root directory and includes a
**path traversal prevention** check:

```javascript
const file = resolve(rendererRoot, `.${decodeURIComponent(url.pathname)}`)
const rel = relative(rendererRoot, file)
if (rel.startsWith("..") || isAbsolute(rel)) {
  // Reject path — blocks attempts like oc://../../etc/passwd
  return new Response("Not found", { status: 404 })
}
```

Requests whose URL host is not `renderer` are also rejected with 404.

(source: packages/desktop/src/main/windows.ts:29-38)
(source: packages/desktop/src/main/windows.ts:184-222)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: CORS Headers Injection

The Desktop app injects `Access-Control-Allow-Origin: *` and
`Access-Control-Allow-Headers: *` headers into all HTTP responses served
through the embedded webview. This is done via Electron's `webRequest`
hooks:

- `onBeforeSendHeaders` — injects CORS request headers
- `onHeadersReceived` — injects CORS response headers

This is separate from the server-level CORS configuration (`opencode serve
--cors`). The Desktop app always allows all cross-origin requests from the
embedded webview, regardless of server CORS settings.

(source: packages/desktop/src/main/windows.ts:161-171)
(source: packages/desktop/src/main/windows.ts:375-379)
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

(source: packages/desktop/src/main/index.ts:104)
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
   quits. The sidecar is spawned unconditionally in `initialize()` at
   `index.ts:317-324`.

2. **Server lifecycle**: The sidecar is spawned during app initialization
   and killed via `killSidecar()` on `before-quit`, `will-quit`, `SIGINT`,
   and `SIGTERM`. It is not restartable independently — if the sidecar
   crashes, the entire Desktop app must be restarted.

3. **Health check**: After spawning, the app waits for the sidecar's health
   endpoint to respond, with a 30-second timeout (`Effect.timeout("30 seconds")`
   at line 338). If the health check fails, the error is logged but the app
   continues startup.

4. **Authentication**: The sidecar is authenticated with a random UUID
   password generated at startup (`const password = randomUUID()`).

5. **Proxy bypass**: Because the sidecar listens on `127.0.0.1`, the app
   automatically adds loopback addresses to `NO_PROXY` (documented in the
   Loopback Proxy Bypass section above).

6. **Port allocation**: The app first finds a free port by creating a
   temporary TCP listener on port 0, then closes it and starts the sidecar
   on that port. If `OPENCODE_PORT` is set in the environment, that port
   is used instead.

The troubleshooting docs mention the sidecar in passing:

> OpenCode Desktop runs a local OpenCode server (the `opencode-cli` sidecar)
> in the background.

But do not explain that the sidecar persists even when connected to an external
server URL, which can cause confusion when users expect the local server to
stop after configuring a remote connection.

(source: packages/desktop/src/main/index.ts:317-324)
(source: packages/desktop/src/main/index.ts:76-81)
(source: packages/desktop/src/main/index.ts:154-157)
(searched: ide.md, windows-wsl.md, troubleshooting.md — found brief mention at troubleshooting.md:37, without architecture details)

---

## Undocumented: Internationalization (16 Languages)

The Desktop app renderer includes localized UI strings in 16 languages:

`ar`, `br`, `bs`, `da`, `de`, `en`, `es`, `fr`, `ja`, `ko`, `no`, `pl`, `ru`, `uk`, `zh`, `zht`

Language files are located in `src/renderer/i18n/` and include translations for
the desktop UI components. The app detects the system locale at startup from
`navigator.languages` and loads the matching translations.

Locale is persisted to `opencode.global.dat` under the `language` key. Both
locale names (e.g., `"en"`) and serialized objects (e.g., `{"locale":"en"}`)
are supported for backward compatibility with the legacy storage format.

This is a renderer-level feature — it affects the desktop app's own UI elements,
not the TUI or CLI interfaces which are separately localized.

(source: packages/desktop/src/renderer/i18n/ — 16 locale files)
(searched: ide.md, windows-wsl.md, troubleshooting.md, config.md — not found in any)

---

## Undocumented: Sidecar IPC Handlers

The Desktop app exposes numerous IPC handlers the webview can invoke for
native capabilities. Beyond those already documented above, these are
unreported:

| Handler | Purpose |
|---------|---------|
| `parseMarkdown` | Renders markdown to HTML using a built-in parser |
| `checkAppExists` | Checks if an external application is installed |
| `resolveAppPath` | Resolves the full path to an installed application |
| `setBackgroundColor` | Synchronizes background color between native window and webview theme |
| `killSidecar` | Forcibly terminates the embedded server process |
| `awaitInitialization` | Waits for the sidecar to signal it's ready |
| `getDefaultServerUrl` | Reads the configured default server URL |
| `setDefaultServerUrl` | Sets the default server URL for remote connections |
| `setPinchZoomEnabled` | Toggles pinch-zoom persistence |
| `getPinchZoomEnabled` | Reads the pinch-zoom enabled state |
| `setTitleBar` | Updates Windows titlebar overlay theme (light/dark mode) |
| `updater` | Runs the auto-updater check |
| `showUpdater` | Shows the update dialog |
| `consumeInitialDeepLinks` | Consumes deep links received during startup |
| `exportDebugLogs` | Exports debug logs for troubleshooting |

These handlers are registered in `registerIpcHandlers()` at
`packages/desktop/src/main/ipc.ts`.

(source: packages/desktop/src/main/index.ts:244-269)
(searched: ide.md, windows-wsl.md, troubleshooting.md — `parseMarkdown`, `checkAppExists`, `resolveAppPath` not found in any)

---

## Undocumented: Native File Dialog IPC

The Desktop app exposes three native file dialogs via IPC that the renderer
can invoke for opening directories, opening files, and saving files:

| Handler | Purpose |
|---------|---------|
| `open-directory-picker` | Opens a native directory chooser. Supports `multiple`, `title`, `defaultPath` options. Returns the selected path(s) or `null` if canceled. |
| `open-file-picker` | Opens a native file chooser. Supports `multiple`, `title`, `defaultPath`, and `extensions` (file filter) options. Returns file metadata (`path`, `name`, `size`) and a read token. |
| `save-file-picker` | Opens a native save dialog. Supports `title` and `defaultPath` options. Returns the chosen file path or `null` if canceled. |
| `read-picked-file` | Reads a file previously selected via `open-file-picker`, using a scoped token that ties access to the originating renderer. |
| `release-picked-files` | Releases the file picker token and its associated file paths. |

The `open-file-picker` handler is notable for its file size enforcement:
it calls `assertAttachmentBudget(files)` (at `ipc.ts:148`) which enforces
a cumulative attachment budget, preventing the renderer from selecting
files that would exceed the size limit for the current session. Files
selected through the dialog are also tracked via `pickedFiles`, scoped
to the renderer's web contents ID.

These are not programmatic APIs — they present native OS dialogs to the
user. There is no way to configure or customize the dialog behavior
through configuration files.

(sources: packages/desktop/src/main/ipc.ts:115-172)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: WSL Integration IPC (Windows Desktop)

The Desktop app has dedicated WSL integration on Windows. The WSL subsystem
includes:

- **WSL servers controller** (`packages/desktop/src/main/wsl/servers.ts`):
  Manages WSL distributions, spawns sidecars inside WSL, and stores
  configuration in `opencode.settings` under the `wslServers` key.

- **WSL IPC handlers** (`packages/desktop/src/main/wsl/ipc.ts`): Exposes
  `getWslConfig`, `setWslConfig`, and `wslPath` handlers for the renderer
  to query and configure WSL integration.

- **WSL sidecar** (`packages/desktop/src/main/wsl/sidecar.ts`): Spawns the
  OpenCode server inside a WSL distribution, bridging the Windows desktop
  app to Linux-based tooling.

WSL initialization happens asynchronously after the sidecar is spawned, only
on Windows (`process.platform === "win32"`). If initialization fails, the
error is logged but does not prevent the app from starting.

The official `windows-wsl.md` docs describe connecting the Desktop app to a
manually-started WSL server via `opencode serve --hostname 0.0.0.0`, but do
not document the automated WSL integration that spawns servers inside WSL
distributions directly from the Desktop app.

(source: packages/desktop/src/main/wsl/servers.ts:14)
(source: packages/desktop/src/main/wsl/ipc.ts:1)
(source: packages/desktop/src/main/index.ts:139-157)
(source: packages/desktop/src/main/index.ts:332-334)
(searched: ide.md, windows-wsl.md, troubleshooting.md — automated WSL integration not found in any)

---

## Undocumented: Background Color Theme Synchronization

The Desktop app synchronizes background color between the native Electron
window and the webview theme. The `setBackgroundColor` IPC handler (at
`windows.ts:55-58`) allows the renderer to update the native window's
background color to match the current UI theme.

```javascript
export function setBackgroundColor(color: string) {
  backgroundColor = color
  BrowserWindow.getAllWindows().forEach((win) => win.setBackgroundColor(color))
}
```

The default background color is derived from the "oc-2" theme variant,
adjusting between light and dark modes based on `nativeTheme.shouldUseDarkColors`.
This prevents a flash of mismatched background color as the webview loads.

(source: packages/desktop/src/main/windows.ts:40-58)
(source: packages/desktop/src/main/windows.ts:22-25)
(searched: ide.md, windows-wsl.md, troubleshooting.md — not found in any)

---

## Undocumented: Auto-Updater Behavior

The Desktop app uses `electron-updater` for automatic updates. The update
cycle works as follows:

1. **Startup**: The updater starts via `updater.start()` at app init, and
   checks for updates every **10 minutes** (configurable timer at
   `index.ts:272`).

2. **Background download**: When an update is found, it is downloaded in the
   background silently. `electron-updater` handles the download.

3. **User prompt**: Once the download is complete, the user is prompted via a
   native dialog with **"Update downloaded. Restart now?"** and "Restart" /
   "Later" buttons. The app does **not** auto-install or force-restart.

4. **Installation**: If the user selects "Restart", the sidecar is killed and
   the app calls `autoUpdater.quitAndInstall()`.

5. **Dev builds**: Updates are only enabled in packaged builds. The `dev`
   channel never checks for updates. The "Check for Updates" menu item is
   disabled when `UPDATER_ENABLED` is false.

The official [config docs](/docs/config#autoupdate) state:

> OpenCode will automatically download any new updates when it starts up.

This describes the CLI's `autoupdate` config option, which auto-installs
updates. The Desktop app uses a different update mechanism (`electron-updater`):
it downloads updates automatically but **always prompts for user confirmation**
before restarting. This means user-facing behavior is closer to
`autoupdate: "notify"` than the CLI's silent auto-update.

(source: packages/desktop/src/main/index.ts:271-274)
(source: packages/desktop/src/main/index.ts:243)
(searched: config.md — general autoupdate docs found at lines 542-551, desktop-specific behavior not mentioned)

---

## Corrections: Tauri-to-Electron Migration Is Active (Not Dead Code)

Previous versions of this errata incorrectly stated that the Tauri-to-Electron
migration function (`migrate()` in `migrate.ts`) was dead code — that it
was never imported or invoked. **This was incorrect.**

The `migrate()` function is:
- **Imported** at `index.ts:40`: `import { migrate } from "./migrate"`
- **Called** at `index.ts:239`: `if (!TEST_ONBOARDING) migrate()`

The migration runs once during app startup, after `app.whenReady()` and only
if the app is not in onboarding test mode. It:

1. Checks if `opencode.settings` contains a `tauriMigrated` flag (line 70)
2. If not set, scans the Tauri Application Support directory (e.g.
   `~/Library/Application Support/ai.opencode.desktop/`) for `.dat` files
3. Copies each `.dat` file's contents into the corresponding `electron-store`,
   without overwriting existing keys (line 57-59)
4. Sets `tauriMigrated: true` to prevent re-migration (line 90)

The migration is harmless on systems that never had a Tauri installation —
it simply logs "no tauri data directory found, nothing to migrate" and
sets the migration flag.

The `tauriMigrated` key that the migration reads and writes is defined in
`migrate.ts:9` as `const TAURI_MIGRATED_KEY = "tauriMigrated"`. It is not
in `store-keys.ts`, which is why it was easy to miss.

(source: packages/desktop/src/main/index.ts:40)
(source: packages/desktop/src/main/index.ts:239)
(source: packages/desktop/src/main/migrate.ts:69-91)

---

## Corrections: `opencode.settings` Stores More Than the Server URL

The troubleshooting docs state:

> `opencode.settings` (desktop default server URL)

This is listed only as a server URL store, but the actual schema contains four
distinct keys: `tauriMigrated`, `defaultServerUrl`, `wslServers`, and
`pinchZoomEnabled`. Deleting this file will also reset the WSL server
configuration (Windows only) and the pinch-zoom setting.

Note: the key is named `wslServers` (plural), not `wslEnabled` as reported
in earlier versions of this errata.

(source: packages/desktop/src/main/store-keys.ts:1-4)
(source: packages/desktop/src/main/migrate.ts:9)
(searched: ide.md, windows-wsl.md, troubleshooting.md — found at troubleshooting.md:156-157, incomplete)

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
may call to query or switch the display backend — are **no-op stubs**:

- `getDisplayBackend` always returns `null`
- `setDisplayBackend` ignores all writes

If the renderer attempts to programmatically switch the display backend, it will
silently fail. The only way to change the backend is via `OC_ALLOW_WAYLAND=1`
before launch.

(source: packages/desktop/src/main/index.ts:259-260)
(searched: ide.md, windows-wsl.md, troubleshooting.md — Wayland/X11 found at troubleshooting.md:119-124, but IPC stubs not mentioned)

---

## Behavioral Note: `ensureLoopbackNoProxy()` Runs Twice

The loopback proxy bypass function `ensureLoopbackNoProxy()` is called twice
during startup:

1. **Before app ready** (line 177): `ensureLoopbackNoProxy()` runs alongside
   `useEnvProxy()` and the proxy-bypass-list switch. At this point, Electron
   has already read proxy environment variables from the initial process env.
2. **Just before sidecar spawn** (line 313): `ensureLoopbackNoProxy()` runs
   again, right before `spawnLocalServer`. This catches any proxy variables
   that may have been modified between early init and sidecar spawning.

This means the proxy bypass is double-guaranteed: even if the user or a
third-party module modifies `NO_PROXY` between the two calls, the loopback
entries are re-inserted before the sidecar connects.

Note: `ensureLoopbackNoProxy()` only adds entries that are **missing** — it
does not remove existing entries or override user-configured proxy bypass
lists.

(source: packages/desktop/src/main/index.ts:83-101)
(source: packages/desktop/src/main/index.ts:313)
