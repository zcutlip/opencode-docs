# Errata Verification Report: themes

## ✅ Verified Claims

### 1. Built-in Theme Coverage — Corrections
- **33 TUI themes exist in source, docs list only 11 (incl. system)** — Verified. Source `theme.tsx:6-38` imports 33 themes, `DEFAULT_THEMES` at `theme.tsx:88-122` registers all 33. Docs table (`themes.md:23-35`) lists 11 entries (system + 10 built-in). The errata's count of "10 built-in themes" correctly excludes `system` which is dynamically generated.
- **22 themes absent from docs table** — Verified against source. The errata table (lines 22-43) correctly lists themes present in source and discovery JSON but absent from `themes.md`.
- **`opencode` theme missing from table** — Verified. Docs intro (`themes.md:3`) says "By default, OpenCode uses our own `opencode` theme" but the theme is absent from the table. Registered at `theme.tsx:110`.
- **Tips view reports count dynamically** — Verified. `tips-view.tsx:4-5` uses `Object.keys(DEFAULT_THEMES).length` to display theme count.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, tui.md - theme table only lists 10 of 33)`. Search is accurate.

### 2. Desktop Themes — Undocumented Feature
- **4 desktop-exclusive themes: AMOLED, Shades of Purple, OC-2, One Dark Pro** — Verified. Discovery JSON lists all four with `source: "desktop"`, `domain: "desktop"`. Theme files exist at `packages/ui/src/theme/themes/*.json`.
- **No mention in official docs** — Verified. Grep of `docs/` for theme names found results only in errata files. `themes.md` and `ide.md` contain no desktop theme documentation.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, ide.md - no mention of desktop-specific themes)`. Search is accurate.

### 3. Plugin Themes — Undocumented Feature
- **`addTheme(name, theme)` at line 177** — Verified. Source `theme.tsx:177-184`: checks name/theme validity, checks `hasTheme(name)`, assigns to `pluginThemes[name]`, calls `syncThemes()`. Returns `false` if name exists.
- **`upsertTheme(name, theme)` at line 186** — Verified. Source `theme.tsx:186-196`: overrides `customThemes[name]` if exists, otherwise assigns to `pluginThemes[name]`.
- **Priority: `DEFAULT_THEMES < pluginThemes < customThemes < systemTheme`** — Verified. Source `theme.tsx:136-148` (`listThemes()`): `const themes = { ...DEFAULT_THEMES, ...pluginThemes, ...customThemes }` with `system` conditionally appended.
- **Plugin theme bundling via `package.json` `oc-themes` field** — Verified. `shared.ts:238-262` (`readPackageThemes()`) reads `pkg.json["oc-themes"]` as an array of relative file paths.
- **Themes synced to `~/.config/opencode/themes/`** — Verified. `runtime.ts:163`: `const dest_dir = meta.scope === "local" ? local_dir : path.join(Global.Path.config, "themes")`.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, tui.md — not found in any)`. Verified accurate.

### 4. Theme Hierarchy — Corrections
- **Missing level: Plugin themes** — Verified. Docs hierarchy (`themes.md:78-83`) lists only 4 levels. Plugin theme injection is an undocumented intermediate layer.
- **Missing level: System theme generation** — Verified. `system` is not a static built-in theme. `listThemes()` conditionally appends `system` at highest priority (`theme.tsx:136-148`).
- **Incorrect CWD priority** — Verified. Docs state CWD has highest priority (`themes.md:83-84`). Actual `getCustomThemes()` (`theme.tsx:483-507`) processes config dir first, then `Filesystem.up({targets: [".opencode"], start: process.cwd()})`, which goes CWD → parent → grandparent → root. Due to `result[name] = ...` (last-write-wins), the root-most `.opencode/themes/` directory has highest priority, not CWD.
- **Source refs confirmed** — `theme.tsx:132-148` (plugin/system priority), `theme.tsx:483-507` (custom theme loading order). Both within ±5 lines of cited ranges.

### 5. Theme Mode Locking — Undocumented Feature
- **`pin(mode)` writes `theme_mode_lock` to KV** — Verified. Source `theme.tsx:386-390`: `kv.set("theme_mode_lock", mode)`, then calls `apply(mode)`.
- **`free()` clears KV and re-applies terminal mode** — Verified. Source `theme.tsx:392-398`: clears `theme_mode_lock` and `theme_mode` from KV, re-reads `renderer.themeMode`, calls `apply()`.
- **`setMode(mode)` pins to specific mode** — Verified. Source `theme.tsx:467-469`: calls `pin(mode)`.
- **Locked state ignores `THEME_MODE` events** — Verified. Source `theme.tsx:400-403`: `if (store.lock) return`.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, tui.md — not found in any)`. Verified accurate.

### 6. Optional Theme Fields — Undocumented Feature
- **`selectedListItemText` — optional, falls back to `background`** — Verified. Source `theme.tsx:231-238`: if undefined, `resolved.selectedListItemText = resolved.background`. Flagged by `_hasSelectedListItemText`.
- **`backgroundMenu` — optional, falls back to `backgroundElement`** — Verified. Source `theme.tsx:241-245`: if undefined, `resolved.backgroundMenu = resolved.backgroundElement`.
- **`thinkingOpacity` — optional, defaults to `0.6`** — Verified. Source `theme.tsx:249`: `const thinkingOpacity = theme.theme.thinkingOpacity ?? 0.6`.
- **These fields are not in the `ThemeColor` type's main loop** — Verified. Source `theme.tsx:225`: the `Object.entries(...).filter()` explicitly excludes these three keys from the main resolution loop.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, tui.md — not found in any)`. Verified accurate.

### 7. Theme Persistence and Selection — Undocumented Feature
- **`/theme` command saves to KV store, not `tui.json`** — Verified. Source `theme.tsx:470-475`: `kv.set("theme", theme)`.
- **Active theme resolution: `config.theme ?? kv.get("theme", "opencode")`** — Verified. Source `theme.tsx:323`.
- **Config re-activates on each TUI start** — Verified. Source `theme.tsx:329-332`: `createEffect` watches `config.theme` and sets `store.active`.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, tui.md — not found in any)`. Verified accurate.

### 8. SIGUSR2 Theme Refresh — Undocumented Feature
- **SIGUSR2 triggers full theme refresh with `renderer.clearPaletteCache()` + `init()`** — Verified. Source `theme.tsx:406-410`.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, tui.md — not found in any)`. Verified accurate. SIGUSR2 grep of `docs/` finds results only in errata file.

### 9. Theme Variant Classification — Undocumented Metadata
- **`hasDark`/`hasLight` fields on each theme** — Verified via discovery JSON. All themes in `themes.json` include these boolean fields.
- **7 dark-only TUI themes: nightowl, nord, osaka-jade, one-dark, opencode, orng, lucent-orng** — Verified. Discovery JSON shows `hasDark: true, hasLight: false` for these 7.
- **All 4 desktop themes have `hasDark: true, hasLight: true`** — Verified. Discovery JSON confirms.
- **No TUI themes are light-only** — Verified. No TUI theme in discovery JSON has `hasDark: false, hasLight: true`.
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md — not found in any)`. Verified accurate.

### 10. System Theme Generation — Behavioral Note
- **`system` is dynamically generated, not static** — Verified. `generateSystem()` at `theme.tsx:516`.
- **Queries terminal for 16-color ANSI palette** — Verified. Source `theme.tsx:352-357`: `renderer.getPalette({ size: 16 })`.
- **Generates gray scale from background luminance** — Verified. `generateGrayScale()` at `theme.tsx:627`.
- **Generates muted text colors** — Verified. `generateMutedTextColor()` at `theme.tsx:681`.
- **Background is transparent (alpha=0)** — Verified. Source `theme.tsx:573`: `background: transparent`. Also source `theme.tsx:519`: `const transparent = RGBA.fromValues(bg.r, bg.g, bg.b, 0)`.
- **Falls back to `"opencode"` if palette can't be read** — Verified. Source `theme.tsx:358-364` and `theme.tsx:369-375`.

### 11. ANSI 256-Color Resolution — Undocumented Behavior
- **`ansiToRgba()` three-tier resolution** — Verified. Source `theme.tsx:258-301`:
  - 0-15: fixed 16-color palette (lines 260-280). ✅
  - 16-231: 6×6×6 color cube (lines 283-291). `index = code - 16`, `b = index % 6`, `g = floor(index/6) % 6`, `r = floor(index/36)`, `val(x) = x === 0 ? 0 : x * 40 + 55`. ✅
  - 232-255: grayscale ramp (lines 294-297). `gray = (code - 232) * 10 + 8`. ✅
- **Doc search protocol** ✅ — Citation present: `(searched: themes.md, tui.md — not found in any)`. Verified accurate.

### 12. `none` and `transparent` Colors — Undocumented Feature
- **Both `"none"` and `"transparent"` resolve to `RGBA(0,0,0,0)`** — Verified. Source `theme.tsx:203`: `if (c === "transparent" || c === "none") return RGBA.fromInts(0, 0, 0, 0)`.
- **Docs only mention `"none"`, not `"transparent"`** — Verified. `themes.md:117` lists `"none"` as the special no-color value. The word "transparent" appears only as a description of `"none"`'s effect, not as a valid value.

### 13. Color Reference Resolution — Behavioral Note
- **`resolveColor` lookup chain** — Verified. Source `theme.tsx:200-221`:
  1. If `RGBA` instance → return as-is
  2. If `"none"` or `"transparent"` → transparent
  3. If hex string (`#...`) → parse
  4. If named reference → look up in `defs[c] ?? theme.theme[c as ThemeColor]`
  5. If number → `ansiToRgba()`
  6. If `{ dark, light }` variant → recurse with active mode
- **Circular reference detection with full chain error** — Verified. Source `theme.tsx:207-209`: `if (chain.includes(c)) { throw new Error(...) }`.
- **Note on errata ordering** — The errata lists hex resolution as step 1 and transparent/none as step 2, but source checks transparent/none before hex. This is a minor ordering difference in the pseudo-code listing that does not affect factual accuracy.

## ⚠️ Partially Correct Claims

### Theme count in docs table
- **Errata says**: "The official docs table lists only 10 built-in themes, with the note 'And more, we are constantly adding new themes.'"
- **Docs table actually lists**: 11 entries — `system`, `tokyonight`, `everforest`, `ayu`, `catppuccin`, `catppuccin-macchiato`, `gruvbox`, `kanagawa`, `nord`, `matrix`, `one-dark`.
- **Issue**: The `system` theme is included in the table but is separately described as a dynamic theme in the docs. The errata writer apparently chose to count only non-system built-in themes (10), which is a reasonable but unstated distinction. The 22 missing themes count is still correct (33 total − 1 system − 10 documented = 22 documented missing).

### `transparent` in docs
- **Errata says**: "The docs document `"none"` as a special value to inherit terminal defaults. The source additionally supports `"transparent"` as an alias"
- **Docs say** (`themes.md:117`): `"none"` - Uses the terminal's default color or transparent
- **Issue**: The word "transparent" does appear in the docs, but only as a description of `"none"`'s effect, not as a supported alias value. The errata clarifies that `"transparent"` is a supported input value, which the docs do not state. This is essentially a minor wording distinction — the claim is factually correct.

## ❌ Incorrect Claims

None found.

## ⚠️ Potential Inferences

- **Desktop themes "accessed through the desktop UI settings panel"** — The errata states this but then caveats that it "has not been verified against the desktop app source code." This is properly flagged as unverified by the errata itself.
- **`hasDark`/`hasLight` "likely controls theme filtering or default mode selection in the UI"** — The errata explicitly labels this as speculation ("This classification likely controls... but it is not exposed to users or documented"). Properly caveated.

## Doc Search Protocol Compliance

Every "undocumented" claim in the errata includes the mandatory search citation with file names searched. All searches reference appropriate documentation files (`themes.md`, `tui.md`, `ide.md`). Independent grep verification confirms that the claimed-undocumented features are indeed absent from the cited official docs. **No protocol violations found.**

## Source Reference Verification

Verified source references (1–5+ checked per the 6+ rule):
- `theme.tsx:6-38` → import lines for 33 themes ✅
- `theme.tsx:88-122` → `DEFAULT_THEMES` registration ✅
- `theme.tsx:132-148` → `listThemes()` with plugin/system priority ✅
- `theme.tsx:177-184` → `addTheme()` function ✅
- `theme.tsx:186-196` → `upsertTheme()` function ✅
- `theme.tsx:200-221` → `resolveColor()` function ✅
- `theme.tsx:203` → transparent/none handling ✅
- `theme.tsx:225` → optional field filtering ✅
- `theme.tsx:231-255` → optional field resolution ✅
- `theme.tsx:258-301` → ANSI 256-color resolution ✅
- `theme.tsx:323` → active theme resolution ✅
- `theme.tsx:352-376` → system theme generation / palette query ✅
- `theme.tsx:386-403` → pin/free/lock handling ✅
- `theme.tsx:406-410` → SIGUSR2 handler ✅
- `theme.tsx:470-475` → theme set() persistence ✅
- `theme.tsx:483-507` → `getCustomThemes()` loading order ✅
- `theme.tsx:516-625` → `generateSystem()` ✅
- `theme.tsx:627-678` → `generateGrayScale()` ✅
- `theme.tsx:681-710` → `generateMutedTextColor()` ✅
- `runtime.ts:627-666` → plugin theme file loading ✅
- `shared.ts:238-262` → `readPackageThemes()` oc-themes field ✅

All source references are accurate within ±5 lines and content supports the claims.

## Desktop/Config Separation

The errata properly keeps `opencode.json`, electron-store/desktop UI, and TUI theme configuration separate. Desktop themes are identified as a separate subsystem with a note about limited verification. No claims conflate portable config with desktop-only settings.

## Overall Assessment

The errata is highly accurate. All claims are factually supported by source code, discovery data, and official documentation. All doc searches are properly cited and verified. No incorrect claims were found. The minor counting discrepancy (10 vs 11 entries in the table) is explained by the reasonable distinction between static built-in themes and the dynamic `system` theme.
