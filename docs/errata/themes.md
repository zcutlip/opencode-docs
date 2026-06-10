# Themes Errata

Analysis of OpenCode's theme system against the official documentation
reveals a significant coverage gap in the built-in themes listing, several
completely undocumented subsystems (desktop themes, plugin themes, theme mode
locking), and a few inaccuracies in the theme hierarchy description.

---

## Corrections: Built-in Theme Coverage

The official docs table lists 11 entries total. Excluding `system` (a
dynamically generated theme, not a built-in named theme), the count of
built-in named themes is 10. The table also includes the note "And more, we
are constantly adding new themes." In reality, there are **33 built-in TUI
themes** embedded in the binary. The documented 10 represent less than a
third of the actual built-in set.

**The following 22 built-in TUI themes are present in the source but absent
from the docs table:**

| Theme | Source |
|---|---|
| `aura` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:6` |
| `catppuccin-frappe` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:9` |
| `carbonfox` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:38` |
| `cobalt2` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:11` |
| `cursor` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:12` |
| `dracula` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:13` |
| `flexoki` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:15` |
| `github` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:16` |
| `material` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:19` |
| `mercury` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:21` |
| `monokai` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:22` |
| `nightowl` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:23` |
| `osaka-jade` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:25` |
| `orng` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:28` |
| `lucent-orng` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:29` |
| `palenight` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:30` |
| `rosepine` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:31` |
| `solarized` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:32` |
| `synthwave84` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:33` |
| `vercel` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:35` |
| `vesper` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:36` |
| `zenburn` | `packages/opencode/src/cli/cmd/tui/context/theme.tsx:37` |

All 33 themes are imported and registered in `DEFAULT_THEMES` starting at line
88 of `theme.tsx`. The home screen tip (`tips-view.tsx:4`) correctly reports
the count as `Object.keys(DEFAULT_THEMES).length`.

### Default theme omitted from table

The docs intro paragraph states "By default, OpenCode uses our own `opencode`
theme" (line 3), yet the `opencode` theme is absent from the built-in themes
table. A user scanning the table to find the default will not see it listed.
The `opencode` theme is registered at line 110 alongside all other built-in
themes and should appear in the table alongside the rest.

(searched: themes.md, tui.md - theme table only lists 10 of 33)

---

## Undocumented Feature: Desktop Themes

The official docs contain no mention of Desktop (IDE) themes. The desktop
application ships with **4 built-in themes** that are entirely separate from
the TUI theme system:

| Theme Name | File |
|---|---|
| `AMOLED` | `packages/ui/src/theme/themes/amoled.json` |
| `Shades of Purple` | `packages/ui/src/theme/themes/shadesofpurple.json` |
| `OC-2` | `packages/ui/src/theme/themes/oc-2.json` |
| `One Dark Pro` | `packages/ui/src/theme/themes/onedarkpro.json` |

Desktop themes are presumably accessed through the desktop UI settings panel,
not through `tui.json` or the `/theme` command — but this is unverified
against the desktop app source code. They use a similar JSON format but are
bundled at build time. The `.opencode/themes/` directory mechanism (verified
against the TUI source) may not apply to desktop themes — this has also not
been verified against the desktop app source code.

(source: packages/ui/src/theme/themes/*.json)

(searched: themes.md, ide.md - no mention of desktop-specific themes)

---

## Undocumented Feature: Plugin Themes

Plugins can register and install themes dynamically, a capability not
mentioned in the official docs. Two functions exist on the plugin API:

**`addTheme(name, theme)`** (line 177): Registers a plugin theme. Returns
`false` if the name already exists (does not override).

**`upsertTheme(name, theme)`** (line 186): Registers or updates a plugin
theme. Overrides existing built-in or plugin themes with the same name.
For custom directory themes, it overrides the in-memory copy (taking effect
immediately) but does not persist the override to the disk file.

Plugin themes sit between built-in themes and custom file-system themes in
the priority order:

```javascript
// Priority: defaults < plugin installs < custom files < generated system
const themes = {
  ...DEFAULT_THEMES,
  ...pluginThemes,
  ...customThemes,
}
```

(searched: themes.md, tui.md — not found in any)
(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:132-148)

Plugins can also bundle theme files via `package.json`'s `oc-themes` field.
These are discovered at plugin load time (`runtime.ts:627-666`) and synced
to the config directory:

```
~/.config/opencode/themes/
```

(source: packages/opencode/src/cli/cmd/tui/plugin/runtime.ts:627-666)

---

## Corrections: Theme Hierarchy

Official docs state that custom theme directories have this priority order
(lowest to highest):

1. Built-in themes
2. User config directory
3. Project root directory
4. Current working directory

The actual code (`theme.tsx:132-148` and `theme.tsx:483-507`) reveals two
omissions and one inaccuracy:

**Missing level: Plugin themes** — Plugin-injected themes (via `addTheme`
or plugin JSON bundling) override built-in themes but are overridden by
custom file-system themes. This level is entirely absent from the docs.

**Missing level: System theme generation** — The `system` theme is
dynamically generated at runtime via terminal palette polling and sits at
the highest priority (always wins for the `"system"` key). This is not a
static built-in theme.

**Incorrect CWD priority** — The docs state CWD has highest priority among
custom directories, but the actual loading order gives highest priority to
the **root-most** `.opencode/themes/` directory (furthest from cwd). The
`getCustomThemes()` function (line 483) collects directories in this order:

```
[~/.config/opencode, ./.opencode, ../.opencode, ../../.opencode, ...]
```

Due to last-write-wins in `result[name] = ...`, the **last** directory
processed (root-most) overrides earlier ones. CWD is the first project
directory processed, making it the *lowest* priority among project
directories, not the highest.

The corrected priority order (lowest to highest):

| Priority | Source | Level |
|---|---|---|
| 1 (lowest) | `DEFAULT_THEMES` | Built-in (binary-embedded) |
| 2 | `pluginThemes` / `addTheme()` | Plugin-injected themes |
| 3 | `customThemes` from `~/.config/opencode/themes/` | User config directory |
| 4 | `customThemes` from CWD `.opencode/themes/` | CWD project directory |
| 5 | `customThemes` from parent `.opencode/themes/` (upward) | Parent project directories |
| 6 (highest) | `systemTheme` (dynamic generation) | System theme (terminal palette) |

(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:132-148,
483-507)

---

## Undocumented Feature: Theme Mode Locking

Users can pin the TUI to dark or light mode, overriding the terminal's
automatic theme switching. This feature is accessible via:

- **`lock()`** / `pin()` — Locks the current mode, writing `theme_mode_lock`
  to KV storage. The terminal's theme mode changes are ignored while locked.
- **`unlock()`** / `free()` — Releases the lock, clearing `theme_mode_lock`
  and `theme_mode` from KV, and re-applies the terminal's current mode.
- **`setMode(mode)`** — Pins to a specific `"dark"` or `"light"` mode.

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
  const mode = renderer.themeMode
  if (mode) apply(mode)
}
```

When locked, the terminal's `CliRenderEvents.THEME_MODE` event is ignored
(line 401: `if (store.lock) return`).

(searched: themes.md, tui.md — not found in any)
(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:386-403)

---

## Undocumented Feature: Optional Theme Fields

The theme JSON format supports three undocumented fields beyond the standard
color properties:

**`selectedListItemText`** — Controls text color for selected list items.
If omitted, falls back to the `background` color for backward compatibility
(line 238). Tracked via internal flag `_hasSelectedListItemText`.

**`backgroundMenu`** — Sets the background color for menu/dropdown panels.
If omitted, falls back to `backgroundElement` (line 245).

**`thinkingOpacity`** — Controls opacity (0.0–1.0) for the "subtle syntax"
style used in model thinking/reasoning blocks. Defaults to `0.6` (line 249).

```json
{
  "theme": {
    "selectedListItemText": "nord4",
    "backgroundMenu": "nord1",
    "thinkingOpacity": 0.4
  }
}
```

(searched: themes.md, tui.md — not found in any)
(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:225-255)

---

## Undocumented Feature: Theme Persistence and Selection

The docs explain setting a theme via `tui.json` and the `/theme` command, but
don't describe the persistence mechanism or resolution fallback chain.

When the `/theme` command or theme list dialog selects a theme, it is saved
to the TUI's **KV store** (a persistent key-value store), not to `tui.json`:

```typescript
set(theme: string) {
  if (!hasTheme(theme)) return false
  setStore("active", theme)
  kv.set("theme", theme)
  return true
}
```

The active theme is resolved with this priority (line 323):

1. `config.theme` from `tui.json` (highest priority, checked on every change)
2. `kv.get("theme")` — previously selected via the theme dialog or `/theme`
3. `"opencode"` — hard-coded fallback if neither is set

```typescript
const active = config.theme ?? kv.get("theme", "opencode")
```

This means selecting a theme via `/theme` overrides `tui.json`'s `theme`
setting until the TUI config explicitly sets a different one. The config
re-activates on each TUI start if present.

(searched: themes.md, tui.md — not found in any)
(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:323, 470-475)

---

## Undocumented Feature: SIGUSR2 Theme Refresh

Sending the `SIGUSR2` signal to the OpenCode process triggers a full theme
refresh, including re-scanning custom theme directories and re-resolving the
system theme from the terminal palette:

```typescript
const refresh = () => {
  renderer.clearPaletteCache()
  init()
}
process.on("SIGUSR2", refresh)
```

This is useful for theme authors iterating on custom themes — instead of
restarting OpenCode, send `SIGUSR2` to re-read theme files:

```bash
kill -SIGUSR2 <opencode-pid>
```

(searched: themes.md, tui.md — not found in any)
(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:406-410)

---

## Undocumented Metadata: Theme Variant Classification

Each built-in theme carries `hasDark` and `hasLight` fields indicating whether
it provides its own dedicated dark or light color variant. While all theme JSON
files define both dark and light color values, these flags track a separate
classification — whether the theme is inherently a "dark" or "light" scheme:

**TUI themes** — Most themes have `hasDark: false, hasLight: false`,
indicating no explicit mode classification. A subset are classified as
dark-only (`hasDark: true, hasLight: false`):

| Theme | `hasDark` | `hasLight` |
|---|---|---|
| `nightowl` | true | false |
| `nord` | true | false |
| `osaka-jade` | true | false |
| `one-dark` | true | false |
| `opencode` | true | false |
| `orng` | true | false |
| `lucent-orng` | true | false |

No TUI themes are classified as light-only; all others are unclassified.

**Desktop themes** — All four desktop-exclusive themes have
`hasDark: true, hasLight: true`, supporting both mode classifications.

This classification likely controls theme filtering or default mode selection
in the UI (e.g., which themes appear in dark vs light mode listings) —
**(speculative: the discovery JSON records flag values but no source code
explains their consumption)**. It is not exposed to users or documented. The
theme system's `mode` state (line 126) tracks the current mode as `"dark"` or
`"light"`, and theme colors are resolved against the active mode regardless of
these flags.

(source: /tmp/opencode-discovery/themes.json - `hasDark`/`hasLight` per theme)
(searched: themes.md — not found in any)

---

## Behavioral Note: System Theme Generation Details

The docs correctly describe the `system` theme's behavior (gray scale
generation, ANSI color usage, terminal defaults preservation), but don't
explain the mechanism.

The `system` theme is **not** a static built-in theme file. It is
dynamically generated by `generateSystem()` (line 516) which:

1. Queries the terminal renderer for its 16-color ANSI palette via
   `renderer.getPalette({ size: 16 })` (line 353)
2. Extracts the terminal's default background and foreground colors
3. Generates a 12-step gray scale based on the background luminance
   (`generateGrayScale()`, line 627)
4. Generates muted text colors appropriate for the background
   (`generateMutedTextColor()`, line 681)
5. Assigns ANSI colors to semantic slots (e.g., `error → red`, `success → green`)

If the terminal's color palette cannot be read (e.g., `getPalette` returns
no data), the `system` theme is removed from the available themes list and
the active theme falls back to `"opencode"` (line 363).

The system theme's background is set to **transparent** (alpha=0) to
preserve terminal transparency:

```typescript
background: transparent,  // RGBA(bg.r, bg.g, bg.b, 0) - preserves terminal background color with alpha=0
```

(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:352-376, 516-625)

---

## Undocumented Behavior: ANSI 256-Color Resolution

The docs state that themes support "ANSI colors: `3` (0-255)" but don't
explain the resolution algorithm. The `ansiToRgba()` function (line 258)
resolves ANSI color codes in three tiers:

| Range | Type | Algorithm |
|---|---|---|
| 0–15 | Standard ANSI | Fixed 16-color palette (black, red, green, yellow, blue, magenta, cyan, white + bright variants) |
| 16–231 | 6×6×6 Color Cube | `index = code - 16`; split into RGB components (`b = index % 6`, `g = floor(index/6) % 6`, `r = floor(index/36)`); each component → `x === 0 ? 0 : x * 40 + 55` |
| 232–255 | Grayscale Ramp | `gray = (code - 232) * 10 + 8` for 24-step grayscale |

(searched: themes.md, tui.md — not found in any)
(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:258-301)

---

## Undocumented Feature: `transparent` Color Value Alias

The docs document `"none"` as a special value to inherit terminal defaults
(see `docs/themes.md:117`). The source additionally supports `"transparent"`
as an alias — both resolve to `RGBA(0,0,0,0)` on line 203:

```typescript
if (c === "transparent" || c === "none") return RGBA.fromInts(0, 0, 0, 0)
```

The `system` theme uses `"transparent"` for its background, while user-
created themes can use either `"none"` or `"transparent"`.

(searched: themes.md — `"none"` documented at line 117, `"transparent"` not found)
(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:203)

---

## Behavioral Note: Color Reference Resolution

The docs mention that color definitions can reference other colors, but don't
specify the lookup order or circular reference protection. The `resolveColor`
function (line 200) resolves references through this chain:

1. If the value is a hex string → parse directly
2. If `"none"` or `"transparent"` → return transparent
3. If it's a named reference → look up in `defs` first, then in
   `theme.theme` keys
4. If it's a number → resolve via ANSI `ansiToRgba()`
5. If it's a `{ dark, light }` variant → recurse with the active mode

Circular references are detected and throw an error with the full chain:

```typescript
if (chain.includes(c)) {
  throw new Error(`Circular color reference: ${[...chain, c].join(" -> ")}`)
}
```

This means a theme color key (e.g., `primary`) cannot reference another theme
color key that circularly references it back. Only `defs` entries and theme
keys are valid reference targets — there is no support for cross-theme
references.

(source: packages/opencode/src/cli/cmd/tui/context/theme.tsx:200-221)
