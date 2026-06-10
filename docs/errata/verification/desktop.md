# Errata Verification Report: desktop

## ✅ Verified Claims

- **Desktop Settings Storage Architecture** — Verified against `main/store.ts:7-17`, `main/migrate.ts:9`, `main/index.ts:252-255`, and `main/constants.ts:7`. Uses `electron-store` under `opencode.settings` (separate from `opencode.json`). Lazily instantiated per comment in `store.ts:7-10`. Three keys (`tauriMigrated`, `defaultServerUrl`, `wslEnabled`) confirmed via `migrate.ts:9` and `index.ts:252-255`. Non-portable machine-local storage (no import/export sync).

- **Automatic Loopback Proxy Bypass** — Verified against `main/index.ts:275-293`. `ensureLoopbackNoProxy()` adds `127.0.0.1`, `localhost`, and `::1` to both `NO_PROXY` and `no_proxy` env vars. Called at startup from `index.ts:75`. Network docs (`network.md:16-17`) show only `localhost,127.0.0.1` (missing `::1`). Docs describe TUI/CLI behavior, not desktop auto-handling.

- **Native Window Management** — Verified against `main/windows.ts:1-2, 67-69, 82-93`. Uses `electron-window-state` (line 1). Default 1280×800 (lines 67-69). macOS: `titleBarStyle: "hidden"`, `trafficLightPosition` (lines 82-86). Windows: `frame: false`, `titleBarOverlay` with theme-adaptive colors (lines 88-93, 46-53).

- **Native Menu Bar (macOS)** — Verified against `main/menu.ts:13-136`. macOS-only guard at line 14. All menu items and shortcuts match: New Session `Shift+Cmd+S` (line 45), Open Project `Cmd+O` (line 46), New Window `Cmd+Shift+N` (line 49), Toggle Sidebar `Cmd+B` (line 71), Toggle Terminal `` Ctrl+` `` (line 72), Check for Updates (line 22), Reload Webview (line 27), Restart (line 31).

- **Zoom Always Resets to 1** — Verified against `main/windows.ts:187-192`. `wireZoom()` sets zoom to 1 on init and resets to 1 on every `zoom-changed` event. Intentional, not a bug.

- **Desktop App Single Instance Lock** — Verified against `main/index.ts:78-80, 83-96, 128-132`. Uses `app.requestSingleInstanceLock()` (line 78). Second instance quits (line 79). `second-instance` handler focuses window (lines 83-90). macOS `open-url` handler (lines 92-96). `focusMainWindow()` defined at lines 128-132.

- **`opencode://` Deep Link Protocol** — Verified against `main/index.ts:62, 83-96, 114, 251`. Registers `app.setAsDefaultProtocolClient("opencode")` at line 114. Deep link handling via `second-instance` (lines 83-90) and `open-url` (lines 92-96). `pendingDeepLinks` queue at line 62. `consumeInitialDeepLinks` handler at line 251.

- **Context Menu with Image Save** — Verified against `main/index.ts:11-12`. Imports `electron-context-menu` (line 11). Configured with `showSaveImageAs: true` (line 12).

- **Sidecar Server Architecture** — Verified against `main/index.ts:98-104, 145-178, 269-273`. Sidecar spawned in `initialize()` (lines 145-178). Killed on `before-quit`/`will-quit` (lines 98-104). `killSidecar()` at lines 269-273. Always spawned regardless of `defaultServerUrl`. Proxy bypass linked via `ensureLoopbackNoProxy()`. Doc mention at troubleshooting.md:37 confirmed as brief.

- **Internationalization (15 Languages)** — Verified by directory listing: 15 i18n `.ts` files in `src/renderer/i18n/` (`pl`, `no`, `ru`, `zht`, `zh`, `ja`, `ko`, `fr`, `en`, `bs`, `es`, `de`, `da`, `br`, `ar`). Import in `renderer/index.tsx:22` (`initI18n`) and locale utilities at line 9 (`loadLocaleDict`, `normalizeLocale`). Renderer-level feature.

- **Display-Backend IPC Are No-Op Stubs** — Verified against `main/ipc.ts:30-31` (type declarations) and `main/index.ts:256-257` (implementations: `async () => null` and `async () => undefined`). Doc mentions `OC_ALLOW_WAYLAND` at troubleshooting.md:119-124, but IPC stubs are undocumented.

- **Tauri-to-Electron Migration** — Verified against `main/migrate.ts:9, 69-91`. `TAURI_MIGRATED_KEY` at line 9. Full migration function at lines 69-91. Checks flag at line 70, copies `.dat` files at lines 84-87, sets flag at lines 80/90. Runs before sidecar spawn in `initialize()`.

- **`opencode.settings` Stores More Than Server URL** — Verified against `main/migrate.ts:9` and `main/index.ts:252-255`. Troubleshooting.md:156 lists it only as `(desktop default server URL)`. Actual store has three keys: `tauriMigrated`, `defaultServerUrl`, `wslEnabled`.

- **Auto-Updater Differs Between CLI and Desktop** — Verified against `main/index.ts:324-338, 342-395, 397-438`. Desktop uses `electron-updater`. `autoDownload = false` (downloads during check), dialog with "Restart"/"Later" buttons (lines 423-430). Config.md:542 describes CLI behavior ("automatically download... when it starts up"). Config.md:551 describes `"notify"` mode. Desktop behavior is different from both.

## ⚠️ Partially Correct Claims

- **Sidecar Server source reference** — The errata cites `ipc.ts:22` for the sidecar architecture, but line 22 is `killSidecar: () => void` in the Deps type definition. The actual sidecar spawning lifecycle is in `index.ts:145-178` and `server.ts`. The source reference follows the discovery JSON's attribution but is imprecise for the full architectural claim. The claim content itself is verified correct.

- **Internationalization source reference** — The errata cites `renderer/index.tsx:9` for the 15-language list. Line 9 is `loadLocaleDict,` (an import), not the actual language file list. The language files are discovered via directory listing in `src/renderer/i18n/`. The claim content is correct (15 languages), but the source reference points to an import line rather than the language files themselves.

## ❌ Incorrect Claims

None found.

## ⚠️ Potential Inferences

- **Sidecar "always running" even with `defaultServerUrl`** — The errata states the sidecar continues running even when connected to a remote server URL. This is supported by `index.ts:140-178` where `spawnLocalServer()` is called unconditionally in `initialize()`, but there is no explicit code branch or comment stating "sidecar stays running when remote URL is configured." The behavior can be reasonably inferred from the code structure but is not explicitly stated in source comments.

- **Display-backend stubs "intended for Wayland/X11 switching"** — The discovery JSON and source code confirm the handlers are no-op stubs. The claim they were "intended for" runtime switching is an inference not present in source code comments. `ipc.ts:30-31` just shows the type declarations; `index.ts:256-257` shows the stub implementations. No comments explain the intent.

- **Migration "before any other initialization, including the embedded sidecar spawn"** — The migration is called from within `initialize()` at `index.ts:140` before the sidecar spawn at line 178. This is verified from code ordering but not explicitly documented as an architectural decision.

## Doc Search Protocol Verification

All doc search citations are present and correctly formatted. Every claim includes the mandatory search citation format. Searched files are appropriate for each claim. No false "undocumented" claims found — features genuinely are absent or only briefly mentioned in official docs:

- troubleshooting.md:156 → bare file path, no explanation
- troubleshooting.md:43 → single menu item mention, no full menu structure
- troubleshooting.md:37 → brief sidecar mention, no architecture details
- network.md:16-17 → TUI/CLI proxy instructions, no desktop auto-handling
- config.md:542-551 → CLI autoupdate, no desktop-specific behavior

## Desktop Config Separation

The errata correctly maintains separation between `electron-store` (desktop UI settings) and `opencode.json`/`opencode.jsonc` (CLI/TUI configuration). No conflation errors found.

## Source Reference Accuracy

All 14 source references checked:
- `migrate.ts:7` ✅ — `getStore` import
- `migrate.ts:9` ✅ — `TAURI_MIGRATED_KEY`
- `index.ts:11` ✅ — context menu import
- `index.ts:75` ✅ — `ensureLoopbackNoProxy()` call
- `index.ts:78` ✅ — `app.requestSingleInstanceLock()`
- `index.ts:83` ✅ — `second-instance` event
- `index.ts:263-265` ✅ — updater IPC handlers
- `windows.ts:1` ✅ — `windowState` import
- `windows.ts:84` ✅ — macOS titlebar config
- `windows.ts:118` ✅ — `wireZoom` call
- `menu.ts:3` ✅ — `UPDATER_ENABLED` import
- `menu.ts:13` ✅ — `createMenu` function signature
- `ipc.ts:22` ✅ — `killSidecar` in Deps type
- `ipc.ts:30` ✅ — `getDisplayBackend` in Deps type

Reference: `renderer/index.tsx:9` is approximately correct (±5 lines rule). Line 9 imports `loadLocaleDict`.

## NEUTRALITY STATEMENT

This report verifies factual accuracy of claims against source code and official documentation. It does not suggest revisions, rewrite sections, or add missing features. Direct quotes are used when flagging issues.
