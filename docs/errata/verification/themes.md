# Errata Verification Report: themes

## ✅ Verified Claims

### Corrections: Built-in Theme Coverage

- **33 built-in TUI themes vs docs listing 10 named themes** — Verified against `theme.tsx:6-38` (33 imports), `theme.tsx:88-121` (all in `DEFAULT_THEMES`), and `docs/themes.md:23-36` (10 named entries + `system` = 11 total rows). The 10 named themes in the docs table are: tokyonight, everforest, ayu, catppuccin, catppuccin-macchiato, gruvbox, kanagawa, nord, matrix, one-dark.

- **22 undocumented theme table** — All 22 themes listed in the errata table are confirmed present in `DEFAULT_THEMES` in `theme.tsx:88-121`. The `opencode` theme (additionally flagged as missing from the table) is imported at line 27 and registered at line 110, but absent from the docs table — despite docs line 3 saying "By default, OpenCode uses our own `opencode` theme."

- **Home screen tip count** — Verified: `tips-view.tsx:4` contains `const themeCount = Object.keys(DEFAULT_THEMES).length`.

### Undocumented Feature: Desktop Themes

- **4 desktop themes** — Confirmed by discovery JSON entries: `amoled`, `shadesofpurple`, `oc-2`, `onedarkpro`. All have `source: "desktop"`, `domain: "desktop"`, and `hasDark: true, hasLight: true`. No mention of desktop themes found in `docs/themes.md` or `docs/ide.md` (grep of `ide.md` for "theme" returned zero matches).

### Undocumented Feature: Plugin Themes

- **`addTheme(name, theme)`** — Verified at `theme.tsx:177-184`. Returns `false` if name already exists (line 180: `if (hasTheme(name)) return false`).
- **`upsertTheme(name, theme)`** — Verified at `theme.tsx:186-196`. Overrides existing custom themes in-memory (line 190), otherwise adds to plugin themes (line 192).
- **Priority order** — Verified at `theme.tsx:136-148`: defaults `<` plugin installs `<` custom files `<` generated system. Comments on lines 137-147 confirm the merge order.
- **`oc-themes` field** — Verified at `shared.ts:238-262`: `readPackageThemes()` reads `pkg.json["oc-themes"]`. Synced via `createThemeInstaller()` at `runtime.ts:148-197`, which copies to `path.join(Global.Path.config, "themes")` (line 163) for global plugins.

### Corrections: Theme Hierarchy

- **Missing level: Plugin themes** — Verified at `theme.tsx:132-148`. `pluginThemes` variable at line 132 is merged between `DEFAULT_THEMES` and `customThemes` in `listThemes()`.
- **Missing level: System theme generation** — Verified at `theme.tsx:133-147`. `systemTheme` is conditionally added at line 146 with highest priority.
- **Incorrect CWD priority** — Verified at `theme.tsx:483-507`. `getCustomThemes()` processes directories as: `[Global.Path.config, CWD, parent1, parent2, ...]`. Due to last-write-wins (`result[name] = ...` on line 503), the **root-most** directory (last processed) has highest priority, not CWD. The docs (`themes.md:78-85`) state "later directories override earlier ones" with CWD listed last, which is incorrect.
- **Corrected priority table** — The 6-level table in the errata matches the actual code behavior.

### Undocumented Feature: Theme Mode Locking

- **`pin(mode)`** — Verified at `theme.tsx:386-390`: sets `store.lock`, writes `theme_mode_lock` to KV, calls `apply(mode)`.
- **`free()`** — Verified at `theme.tsx:392-398`: clears `store.lock`, removes `theme_mode_lock` and `theme_mode` from KV, re-applies terminal mode.
- **`setMode(mode)`** — Verified at `theme.tsx:467-468`: calls `pin(mode)`.
- **THEME_MODE event ignored when locked** — Verified at `theme.tsx:400-403`: `if (store.lock) return` before `apply(mode)`.
- **`lock()`/`unlock()` wrappers** — Verified at `theme.tsx:461-465`: call `pin(store.mode)` and `free()` respectively.

### Undocumented Feature: Optional Theme Fields

- **`selectedListItemText`** — Verified at `theme.tsx:231-239`: falls back to `resolved.background` if undefined. Tracked via `_hasSelectedListItemText` (line 232).
- **`backgroundMenu`** — Verified at `theme.tsx:241-246`: falls back to `resolved.backgroundElement` if undefined.
- **`thinkingOpacity`** — Verified at `theme.tsx:248-249`: defaults to `0.6` (`theme.theme.thinkingOpacity ?? 0.6`).

### Undocumented Feature: Theme Persistence and Selection

- **KV store usage** — Verified at `theme.tsx:470-475`: `set()` writes `kv.set("theme", theme)`.
- **Priority resolution** — Verified at `theme.tsx:323`: `const active = config.theme ?? kv.get("theme", "opencode")`. Config (`tui.json`) has highest priority.
- **Config re-activation** — Verified at `theme.tsx:329-332`: `createEffect` watches `config.theme` and sets active.

### Undocumented Feature: SIGUSR2 Theme Refresh

- Verified at `theme.tsx:406-410`: `refresh()` calls `renderer.clearPaletteCache()` and `init()`, registered as `process.on("SIGUSR2", refresh)`.

### Undocumented Metadata: Theme Variant Classification

- **`hasDark`/`hasLight` values** — Verified against discovery JSON:
  - TUI themes with `hasDark: true`: nightowl, nord, osaka-jade, one-dark, opencode, orng, lucent-orng (7 themes).
  - All other TUI themes: `hasDark: false, hasLight: false`.
  - All desktop themes: `hasDark: true, hasLight: true` (4 themes).
- Errata notes the consumption is speculative — fair statement, no source code was found explaining how these flags are consumed.

### Behavioral Note: System Theme Generation Details

- **Not a static file** — Verified at `theme.tsx:516`: `generateSystem()` creates the theme dynamically.
- **Terminal palette query** — Verified at `theme.tsx:352-357`: `renderer.getPalette({ size: 16 })`.
- **Background/foreground extraction** — Verified at `theme.tsx:517-518`.
- **Gray scale generation** — Verified at `theme.tsx:529` calling `generateGrayScale()` (defined at line 627).
- **Muted text color generation** — Verified at `theme.tsx:530` calling `generateMutedTextColor()` (defined at line 681).
- **Fallback to "opencode" if no palette** — Verified at `theme.tsx:358-363`: sets `systemTheme = undefined` and falls back to `"opencode"`.
- **Transparent background** — Verified at `theme.tsx:519`: `const transparent = RGBA.fromValues(bg.r, bg.g, bg.b, 0)`, used on line 573.

### Undocumented Behavior: ANSI 256-Color Resolution

- Verified at `theme.tsx:258-301`:
  - 0–15: Fixed 16-color palette (lines 261-279)
  - 16–231: 6×6×6 color cube (lines 283-291) — formula `val = x === 0 ? 0 : x * 40 + 55` confirmed at line 289
  - 232–255: Grayscale ramp (lines 294-297) — formula `gray = (code - 232) * 10 + 8` confirmed at line 295

### Undocumented Feature: `transparent` Color Value Alias

- Verified at `theme.tsx:203`: `if (c === "transparent" || c === "none") return RGBA.fromInts(0, 0, 0, 0)`.
- Docs `themes.md:117` documents `"none"` only. `"transparent"` is an undocumented alias.

### Behavioral Note: Color Reference Resolution

- Verified at `theme.tsx:200-221`:
  - Hex parsing at line 205
  - `"none"`/`"transparent"` at line 203
  - Named reference lookup: `defs[c] ?? theme.theme[c]` at line 211
  - ANSI resolution at line 218 (`ansiToRgba()`)
  - Dark/light variant recursion at line 220
- **Circular reference detection** — Verified at lines 207-209: `if (chain.includes(c))` throws error with full chain.

---

## Doc Search Protocol Verification

All undocumented/NOT FOUND claims include mandatory `(searched: ...)` citations. Cross-checks confirm:

| Claim | Searched | Verified |
|---|---|---|
| Desktop themes | `themes.md, ide.md` | ✅ — Neither file mentions desktop themes |
| Plugin themes | `themes.md, tui.md` | ✅ — Neither file mentions plugin themes API |
| Theme mode locking | `themes.md, tui.md` | ✅ — Neither file describes lock/unlock |
| Optional theme fields | `themes.md, tui.md` | ✅ — Neither file mentions `selectedListItemText`, `backgroundMenu`, or `thinkingOpacity` |
| Theme persistence | `themes.md, tui.md` | ✅ — Neither file describes KV store mechanism |
| SIGUSR2 refresh | `themes.md, tui.md` | ✅ — Neither file mentions SIGUSR2 |
| Theme variant classification | `themes.md` | ✅ — `themes.md` does not describe `hasDark`/`hasLight` |
| ANSI 256-color algorithm | `themes.md, tui.md` | ✅ — Neither file describes resolution algorithm |
| `transparent` alias | `themes.md` | ✅ — `themes.md:117` documents `"none"` only; no mention of `"transparent"` |
| Color reference resolution | `themes.md` | ✅ — `themes.md` states "Color references: `\"primary\"` or custom definitions" without explaining the lookup chain or circular detection |

No issues found with doc search protocol.

---

## Source Reference Verification

All source references checked (10 total, all verified):

| Claim | File:Line | Status |
|---|---|---|
| `opencode` theme in DEFAULT_THEMES | `theme.tsx:110` | ✅ |
| `addTheme()` returns false if exists | `theme.tsx:180` | ✅ |
| `upsertTheme()` custom override | `theme.tsx:189-190` | ✅ |
| Plugin themes merge order | `theme.tsx:132-148` | ✅ |
| `getCustomThemes()` directory order | `theme.tsx:483-507` | ✅ |
| Theme mode lock `if (store.lock) return` | `theme.tsx:401` | ✅ |
| SIGUSR2 refresh | `theme.tsx:406-410` | ✅ |
| `getPalette({ size: 16 })` | `theme.tsx:354` | ✅ |
| `ansiToRgba()` grayscale formula | `theme.tsx:295` | ✅ |
| `"transparent"` alias check | `theme.tsx:203` | ✅ |
| Circular reference chain error | `theme.tsx:207-209` | ✅ |

---

## ⚠️ Potential Inferences

- **Desktop themes access mechanism** — The errata states "Desktop themes are presumably accessed through the desktop UI settings panel, not through `tui.json` or the `/theme` command — but this is unverified against the desktop app source code." This inference is explicitly flagged by the writer as unverified. ✅ Properly caveated.
- **`hasDark`/`hasLight` consumption** — The errata states "This classification likely controls theme filtering or default mode selection in the UI... **(speculative: the discovery JSON records flag values but no source code explains their consumption)**." This is explicitly flagged as speculative. ✅ Properly caveated.

---

## Summary

- ✅ **Verified claims**: All 30+ claims across 12 sections are factually accurate against source code and discovery JSON.
- ⚠️ **Partially correct**: None found.
- ❌ **Incorrect**: None found.
- ⚠️ **Inferences**: 2 speculative claims, both properly identified as such by the writer.
