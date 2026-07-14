# Themes Errata

Analysis of OpenCode's theme system against the official documentation reveals significant coverage gaps. The built-in themes listing omits 23 of 33 TUI themes, the desktop (IDE) theme system is entirely undocumented, and several subsystems — plugin themes, theme mode locking, terminal notification sequences, and system theme generation internals — have no documentation at all.

---

## Corrections: Built-in Theme Coverage

The official docs table lists 11 entries total (including `system`). Excluding `system` (a dynamically generated theme, not a static built-in), the count of documented named themes is 10. The table includes the note "And more, we are constantly adding new themes." In reality, there are **33 built-in TUI themes** embedded in the binary via `DEFAULT_THEMES`. The documented 10 represent less than a third of the actual built-in set.

**The following 23 built-in TUI themes are present in the source but absent from the docs table:**

| Theme | Source Import |
|---|---|
| `aura` | `packages/tui/src/theme/index.ts:2` |
| `catppuccin-frappe` | `packages/tui/src/theme/index.ts:5` |
| `catppuccin-macchiato` | `packages/tui/src/theme/index.ts:6` (present in docs) |
| `carbonfox` | `packages/tui/src/theme/index.ts:4` |
| `cobalt2` | `packages/tui/src/theme/index.ts:8` |
| `cursor` | `packages/tui/src/theme/index.ts:9` |
| `dracula` | `packages/tui/src/theme/index.ts:10` |
| `flexoki` | `packages/tui/src/theme/index.ts:12` |
| `github` | `packages/tui/src/theme/index.ts:13` |
| `material` | `packages/tui/src/theme/index.ts:17` |
| `matrix` | (present in docs) |
| `mercury` | `packages/tui/src/theme/index.ts:19` |
| `monokai` | `packages/tui/src/theme/index.ts:20` |
| `nightowl` | `packages/tui/src/theme/index.ts:21` |
| `nord` | (present in docs) |
| `orng` | `packages/tui/src/theme/index.ts:25` |
| `lucent-orng` | `packages/tui/src/theme/index.ts:16` |
| `osaka-jade` | `packages/tui/src/theme/index.ts:26` |
| `palenight` | `packages/tui/src/theme/index.ts:27` |
| `rosepine` | `packages/tui/src/theme/index.ts:28` |
| `solarized` | `packages/tui/src/theme/index.ts:29` |
| `synthwave84` | `packages/tui/src/theme/index.ts:30` |
| `vercel` | `packages/tui/src/theme/index.ts:32` |
| `vesper` | `packages/tui/src/theme/index.ts:33` |
| `zenburn` | `packages/tui/src/theme/index.ts:34` |
| `opencode` | `packages/tui/src/theme/index.ts:24` (docs default, but absent from table) |

All 33 themes are imported and registered in `DEFAULT_THEMES` at lines 130–164 of `theme/index.ts`.

### Default theme omitted from table

The docs intro paragraph states "By default, OpenCode uses our own `opencode` theme" (line 3 of themes.md), yet the `opencode` theme is absent from the built-in themes table. A user scanning the table to find the default will not see it listed. The `opencode` theme is registered at `theme/index.ts:152` alongside all other built-in themes and should appear in the table.

(searched: themes.md — theme table only lists 10 of 33)
(source: packages/tui/src/theme/index.ts:130-164)

---

## Undocumented Feature: Desktop (IDE) Themes

The official docs contain no mention of Desktop (IDE) themes. The desktop application (`packages/ui/`) ships with **37 built-in themes** that are a completely separate system from the TUI theme system — different schema, different loading mechanism, different persistence.

### Schema Differences

Desktop themes use `$schema: "https://opencode.ai/desktop-theme.json"` (TUI themes use `"https://opencode.ai/theme.json"`):

```typescript
export interface DesktopTheme {
  $schema?: string
  name: string        // Display name, e.g. "Shades of Purple"
  id: string          // Identifier, e.g. "shadesofpurple"
  light: ThemeVariant // Full light palette
  dark: ThemeVariant  // Full dark palette
}
```

(source: packages/ui/src/theme/types.ts:44-50)

Each variant contains either `seeds` (generative color seeds) or `palette` (fully-specified hex colors), with optional `overrides` and `v2Overrides` for customization (source: `packages/ui/src/theme/types.ts:40-42`).

### Desktop-Exclusive Themes

Four desktop themes have no TUI equivalent. They exist only in `packages/ui/src/theme/themes/`:

| Theme Name | ID | File |
|---|---|---|
| `AMOLED` | `amoled` | `packages/ui/src/theme/themes/amoled.json` |
| `Shades of Purple` | `shadesofpurple` | `packages/ui/src/theme/themes/shadesofpurple.json` |
| `OC-2` | `oc-2` | `packages/ui/src/theme/themes/oc-2.json` |
| `One Dark Pro` | `onedarkpro` | `packages/ui/src/theme/themes/onedarkpro.json` |

The default desktop theme is `oc-2` (`context.tsx:177`). Legacy `oc-1` references are normalized to `oc-2` (`context.tsx:88`).

(searched: themes.md, ide.md — no mention of desktop-specific themes or schema)

### Loading and Persistence

Desktop themes are loaded lazily via `import.meta.glob` (`context.tsx:28`) — only the default (`oc-2`) is embedded at build time. Theme selection persists to `localStorage` — not electron-store — using these keys:

| Key | Purpose |
|---|---|
| `opencode-theme-id` | Selected theme ID |
| `opencode-color-scheme` | Color scheme: `"light"`, `"dark"`, or `"system"` |
| `opencode-theme-css-light` | Cached light variant CSS |
| `opencode-theme-css-dark` | Cached dark variant CSS |

(source: packages/ui/src/theme/context.tsx:14-19, 177-178)

Non-default themes cache their resolved CSS in localStorage (`context.tsx:141, 170`), so the theme renders immediately on next load before the JSON is re-fetched.

### Application

Unlike TUI themes which use `RGBA` objects in memory, desktop themes are applied by injecting CSS variables into the document:

```typescript
function applyThemeCss(theme: DesktopTheme, themeId: string, mode: "light" | "dark") {
  const tokens = resolveThemeVariant(variant, isDark)
  const css = themeToCss(tokens)
  // Injects <style id="oc-theme"> and sets data-theme / data-color-scheme on <html>
}
```

(source: packages/ui/src/theme/context.tsx:133-160)

Two resolved CSS variable systems exist simultaneously — `v1` tokens via `resolveThemeVariant`/`themeToCss` and `v2` tokens via `resolveThemeVariantV2`/`themeV2ToCss`.

### Color Scheme Switching

Desktop supports three modes via `setColorScheme("light" | "dark" | "system")` (`context.tsx:307`). System mode listens to `prefers-color-scheme` media query (`context.tsx:255-260`).

### Theme Preview System

Desktop themes support a preview/commit workflow for browsing themes without committing:

- `previewTheme(id)` — temporarily apply a theme for preview
- `previewColorScheme(scheme)` — preview a color scheme
- `commitPreview()` — persist previewed theme/scheme
- `cancelPreview()` — revert to saved theme/scheme

(source: packages/ui/src/theme/context.tsx:324-367)

### Plugin/Registration

Desktop supports registering external themes via `registerTheme(theme: DesktopTheme)` (`context.tsx:323`), allowing plugins or custom theme loading. This is analogous to `addTheme`/`upsertTheme` in the TUI system but operates on the `DesktopTheme` type.

(source: packages/ui/src/theme/context.tsx:323)

---

## Undocumented Feature: Plugin Themes (TUI)

Plugins can register and install themes dynamically in the TUI, a capability not mentioned in the official docs. Two functions exist on the `theme/index.ts` module:

**`addTheme(name, theme)`** (line 220): Registers a plugin theme. Returns `false` if the name already exists (does not override).

**`upsertTheme(name, theme)`** (line 229): Registers or updates a plugin theme. If a custom directory theme exists with the same name, it overrides the in-memory copy (taking effect immediately) but does not persist to the disk file.

Plugin themes sit between built-in themes and custom file-system themes in the priority order:

```javascript
// Priority: defaults < plugin installs < custom files < generated system
function listThemes() {
  const themes = {
    ...DEFAULT_THEMES,
    ...pluginThemes,   // <-- plugin-injected themes
    ...customThemes,   // <-- file-system themes
  }
  if (!systemTheme) return themes
  return { ...themes, system: systemTheme }
}
```

(source: packages/tui/src/theme/index.ts:166-183, 220-238)

(searched: themes.md — not found in any)

---

## Corrections: Theme Hierarchy (TUI)

Official docs state that custom theme directories have this priority order (lowest to highest):

1. Built-in themes
2. User config directory (`~/.config/opencode/themes/`)
3. Project root directory (`.opencode/themes/`)
4. Current working directory (`./.opencode/themes/`)

The actual code reveals two omissions and one inaccuracy.

**Missing level: Plugin themes** — Plugin-injected themes (via `addTheme`) override built-in themes but are overridden by custom file-system themes. This level is entirely absent from the docs.

**Missing level: System theme generation** — The `system` theme is dynamically generated at runtime via terminal palette polling and sits at the highest priority (always wins for the `"system"` key). This is not a static built-in theme.

**Incorrect CWD priority** — The docs state CWD has highest priority among custom directories, but the actual loading order gives highest priority to the **root-most** `.opencode/themes/` directory (furthest from cwd). The `discover()` function (`theme.tsx:38-44`) collects directories in this order:

```typescript
const directories = [Global.Path.config]            // ~/.config/opencode
for (let current = process.cwd(); ; current = path.dirname(current)) {
  directories.push(path.join(current, ".opencode"))  // cwd, parent, grandparent, ...
  if (path.dirname(current) === current) break
}
```

The `discoverThemes()` function (`theme.tsx:52-61`) uses `result[name] = theme`, making each subsequent directory override the previous. Since root-most is last, it wins.

**The corrected priority order (lowest to highest):**

| Priority | Source | Level |
|---|---|---|
| 1 (lowest) | `DEFAULT_THEMES` | Built-in (binary-embedded) |
| 2 | `pluginThemes` / `addTheme()` | Plugin-injected themes |
| 3 | `~/.config/opencode/themes/` | User config directory |
| 4 | `./.opencode/themes/` (CWD) | CWD project directory |
| 5 | `../.opencode/themes/` (parent) | Parent directories, up to root |
| 6 (highest) | `generateSystem()` | System theme (terminal palette) |

(source: packages/tui/src/context/theme.tsx:38-61; packages/tui/src/theme/index.ts:171-183)

---

## Undocumented Feature: Theme Mode Locking (TUI)

Users can pin the TUI to dark or light mode, overriding the terminal's automatic theme switching:

- **`pin(mode)`** — Locks to a specific mode, writing `theme_mode_lock` to KV storage. Defaults to the current mode if not specified.
- **`free()`** — Releases the lock, clearing `theme_mode_lock` and `theme_mode` from KV, then re-applies the terminal's current mode.
- **`locked()`** — Returns `true` if mode is locked (`store.lock !== undefined`).

```typescript
function pin(mode: "dark" | "light" = store.mode) {
  setStore("lock", mode)
  kv.set("theme_mode_lock", mode)
  apply(mode)
}

function free() {
  setStore("lock", undefined)
  kv.set("theme_mode_lock", undefined)
  kv.set("theme_mode", undefined)
  refreshSystemTheme(renderer.themeMode ?? store.mode)
}
```

When locked, the terminal's `CliRenderEvents.THEME_MODE` event is ignored (line 223: `if (store.lock) return`).

(source: packages/tui/src/context/theme.tsx:209-225)

(searched: themes.md — not found in any)

---

## Undocumented Feature: Optional Theme Fields (TUI)

The theme JSON format supports three undocumented fields beyond the standard color properties.

**`selectedListItemText`** — Controls text color for selected list items. If omitted, falls back to the `background` color for backward compatibility (line 279). Tracked via internal flag `_hasSelectedListItemText`.

**`backgroundMenu`** — Sets the background color for menu/dropdown panels. If omitted, falls back to `backgroundElement` (line 288).

**`thinkingOpacity`** — Controls opacity (0.0–1.0) for the "subtle syntax" style used in model thinking/reasoning blocks. Defaults to `0.6` (line 292).

```json
{
  "theme": {
    "selectedListItemText": "nord4",
    "backgroundMenu": "nord1",
    "thinkingOpacity": 0.4
  }
}
```

(source: packages/tui/src/theme/index.ts:275-298)

(searched: themes.md — not found in any)

---

## Undocumented Feature: Theme Persistence and Selection (TUI)

The docs explain setting a theme via `tui.json` and the `/theme` command, but don't describe the persistence mechanism or resolution fallback chain.

When the `/theme` command or theme list dialog selects a theme, it is saved to the TUI's **KV store** (a persistent key-value store), not to `tui.json`:

```typescript
set(theme: string) {
  if (!hasTheme(theme)) return false
  setStore("active", theme)
  kv.set("theme", theme)
  return true
}
```

The active theme is resolved with this priority (line 121):

1. `config.theme` from `tui.json` (highest priority, checked reactively)
2. `kv.get("theme")` — previously selected via the theme dialog or `/theme` command
3. `"opencode"` — hard-coded fallback if neither is set

```typescript
const active = config.theme ?? kv.get("theme", "opencode")
```

This means selecting a theme via `/theme` overrides `tui.json`'s `theme` setting until the TUI config explicitly sets a different one. The config re-activates on each TUI start if present.

(source: packages/tui/src/context/theme.tsx:121, 256-267, 293-298)

(searched: themes.md — not found in any)

---

## Undocumented Feature: SIGUSR2 Theme Refresh (TUI)

Sending the `SIGUSR2` signal to the OpenCode process triggers a full theme refresh, including re-scanning custom theme directories and re-resolving the system theme from the terminal palette:

```typescript
themeSource.subscribeRefresh(refresh)  // Sets up SIGUSR2 handler
// ...
const refresh = () => {
  // Clears pending timeouts, runs refresh at staggered delays
  for (const timeout of themeRefreshTimeouts) clearTimeout(timeout)
  themeRefreshTimeouts = THEME_REFRESH_DELAYS.map((delay) =>
    setTimeout(() => {
      refreshSystemTheme()
      if (delay === THEME_REFRESH_DELAYS.last) void syncCustomThemes()
    }, delay),
  )
}
```

This is useful for theme authors iterating on custom themes — instead of restarting OpenCode, send `SIGUSR2` to re-read theme files:

```bash
kill -SIGUSR2 <opencode-pid>
```

Theme refresh uses staggered delays of `[250, 1000]` milliseconds (`theme.tsx:82`), with custom theme file re-scan only on the final delay. The system theme is refreshed on every delay since it's in-memory.

(source: packages/tui/src/context/theme.tsx:47-49, 82, 235-244)

(searched: themes.md — not found in any)

---

## Undocumented Feature: Terminal Theme Notification Sequences (TUI)

The TUI listens for two terminal escape sequences that trigger a system theme refresh:

| Sequence | Meaning |
|---|---|
| `\x1b[?997;1n` | Terminal theme mode changed (light) |
| `\x1b[?997;2n` | Terminal theme mode changed (dark) |

```typescript
const handleThemeNotification = (sequence: string) => {
  if (sequence !== "\x1b[?997;1n" && sequence !== "\x1b[?997;2n") return false
  queueMicrotask(() => refreshSystemTheme())
  return false
}
renderer.prependInputHandler(handleThemeNotification)
```

When a terminal changes its theme (e.g., macOS dark mode toggle), the terminal sends these sequences. OpenCode intercepts them via the input handler and re-generates the system theme from the terminal's updated palette. This mechanism is entirely undocumented.

(source: packages/tui/src/context/theme.tsx:228-233)

(searched: themes.md — not found in any)

---

## Behavioral Note: System Theme Generation Details (TUI)

The docs correctly describe the `system` theme's high-level behavior (gray scale generation, ANSI color usage, terminal defaults preservation), but don't explain the implementation mechanism.

The `system` theme is **not** a static built-in theme file. It is dynamically generated by `generateSystem()` (`theme/index.ts:360`) which:

1. Queries the terminal renderer for its 16-color ANSI palette via `renderer.getPalette({ size: 16 })` (theme.tsx:157)
2. Extracts the terminal's default background and foreground colors
3. Generates a 12-step gray scale based on the background luminance (`generateGrayScale()`, theme/index.ts:471)
4. Generates muted text colors appropriate for the background (`generateMutedTextColor()`, theme/index.ts:525)
5. Maps ANSI colors to semantic slots (e.g., `error → red`, `success → green`)

If the terminal's color palette cannot be read (e.g., `getPalette` returns no data), the system theme is removed from the available themes list and the active theme falls back to `"opencode"`:

```typescript
if (!colors.palette[0]) {
  setSystemTheme(undefined)
  if (store.active === "system") setStore("active", "opencode")
  return
}
```

(source: packages/tui/src/context/theme.tsx:155-179; packages/tui/src/theme/index.ts:360-469)

The system theme's background is set to **transparent** (alpha=0) to preserve terminal transparency:

```typescript
const transparent = RGBA.fromValues(bg.r, bg.g, bg.b, 0)
// ...
background: transparent,
```

(source: packages/tui/src/theme/index.ts:363, 417)

### System Refresh Deduplication

System theme refreshes are deduplicated with a running/queued mechanism (`theme.tsx:181-200`). If a refresh is already in progress, the next request is queued and executed after the current one completes. This prevents thundering-herd issues when multiple theme change events arrive simultaneously.

(source: packages/tui/src/context/theme.tsx:181-200)

---

## Undocumented Behavior: ANSI 256-Color Resolution (TUI)

The docs state that themes support "ANSI colors: `3` (0-255)" but don't explain the resolution algorithm. The `ansiToRgba()` function (`theme/index.ts:301`) resolves ANSI color codes in three tiers:

| Range | Type | Algorithm |
|---|---|---|
| 0–15 | Standard ANSI | Fixed 16-color palette (black, red, green, yellow, blue, magenta, cyan, white + bright variants) |
| 16–231 | 6×6×6 Color Cube | `index = code - 16`; split into RGB components (`b = index % 6`, `g = floor(index/6) % 6`, `r = floor(index/36)`); each component → `x === 0 ? 0 : x * 40 + 55` |
| 232–255 | Grayscale Ramp | `gray = (code - 232) * 10 + 8` for 24-step grayscale |

Invalid codes (> 255) resolve to black (`RGBA(0, 0, 0)`).

(source: packages/tui/src/theme/index.ts:301-344)

(searched: themes.md — not found in any)

---

## Undocumented Feature: `transparent` Color Value Alias (TUI)

The docs document `"none"` as a special value to inherit terminal defaults (themes.md:117). The source additionally supports `"transparent"` as an alias — both resolve to `RGBA(0,0,0,0)` on line 246 of `theme/index.ts`:

```typescript
if (c === "transparent" || c === "none") return RGBA.fromInts(0, 0, 0, 0)
```

The `system` theme uses `"transparent"` for its background (line 417), while user-created themes can use either `"none"` or `"transparent"`.

(searched: themes.md — `"none"` documented at line 117, `"transparent"` not found)
(source: packages/tui/src/theme/index.ts:246)

---

## Behavioral Note: Color Reference Resolution (TUI)

The docs mention that color definitions can reference other colors, but don't specify the lookup order or circular reference protection. The `resolveColor()` function (`theme/index.ts:243`) resolves references through this chain:

1. If the value is an `RGBA` instance → return as-is
2. If a hex string → parse directly
3. If `"none"` or `"transparent"` → return transparent
4. If it's a named reference → look up in `defs` first, then in `theme.theme` keys
5. If it's a number → resolve via ANSI `ansiToRgba()`
6. If it's a `{ dark, light }` variant → recurse with the active mode

Circular references are detected and throw an error with the full chain:

```typescript
if (chain.includes(c)) {
  throw new Error(`Circular color reference: ${[...chain, c].join(" -> ")}`)
}
```

This means a theme color key (e.g., `primary`) cannot reference another theme color key that circularly references it back. Only `defs` entries and theme keys are valid reference targets — there is no support for cross-theme references.

(source: packages/tui/src/theme/index.ts:243-264)

---

## Behavioral Note: Proxy-Based Theme Access (TUI)

The active theme is exposed via a JavaScript `Proxy` that forwards all property access to the underlying reactive value:

```typescript
theme: new Proxy(values(), {
  get(_target, prop) {
    return values()[prop]
  },
})
```

(source: packages/tui/src/context/theme.tsx:275-280)

This enables dynamic re-rendering — any component that reads `theme.background`, `theme.primary`, etc. will automatically re-render when the theme changes, without explicit subscriptions.

---

## Undocumented Feature: Desktop Theme Seeds/Palette Schema

Desktop themes can define color either through a full `palette` or through generative `seeds` that produce derivative colors algorithmically. **However, no built-in desktop theme uses the `seeds` approach** — all 37 built-in themes (including OC-2) fully specify their colors via `palette`.

```typescript
type ThemeVariant =
  | { seeds: ThemeSeedColors; palette?: never }
  | { palette: ThemePaletteColors; seeds?: never }
```

(source: packages/ui/src/theme/types.ts:40-42)

The `ThemeSeedColors` interface defines: `neutral`, `primary`, `success`, `warning`, `error`, `info`, `interactive`, `diffAdd`, `diffDelete` — 9 hex colors that would generate the full token set algorithmically if used.

(source: packages/ui/src/theme/types.ts:9-19)

This seed-to-palette resolution mechanism is entirely undocumented. The `seeds` type is available in the schema but unused by any shipped theme — likely intended for future plugin-provided themes or external theme generators.

(searched: themes.md, ide.md — not found in any; all 37 theme JSON files under packages/ui/src/theme/themes/ use `palette`, none use `seeds`)

---

## Behavioral Note: `selectedForeground()` Contrast Calculation (TUI)

The `selectedForeground()` function (`theme/index.ts:95`) determines the text color for selected list items with three cases:

1. If the theme explicitly defines `selectedListItemText`, use it directly
2. If the background is transparent, calculate contrast against the actual background (or fall back to `primary`), and return black or white based on luminance
3. Otherwise, fall back to `theme.background`

The luminance calculation uses the classic W3C formula `0.299 * R + 0.587 * G + 0.114 * B` and thresholds at 0.5.

(source: packages/tui/src/theme/index.ts:95-111)

This logic handles the case where a theme has a transparent background and needs to ensure list item text remains readable — not documented in the official docs.

(searched: themes.md — not found in any)
