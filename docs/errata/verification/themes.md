# Errata Verification Report: themes

## ✅ Verified Claims

- **33 built-in TUI themes vs docs listing 10** — Verified against `theme.tsx:6-38` (33 import statements) and `DEFAULT_THEMES` at `theme.tsx:88-122` (33 entries). Official docs table has 11 entries (including `system`), with 10 named themes. The source confirms 33 total.

- **22 specific themes absent from docs table** — Verified against `theme.tsx:88-122` and `docs/themes.md:23-36`. The 22 themes listed in the table are all registered in `DEFAULT_THEMES` and absent from the docs table.

- **`opencode` theme omitted from docs table** — Verified against `docs/themes.md:23-36` (table does not include `opencode`) and `theme.tsx:110` (registered in `DEFAULT_THEMES`).

- **Desktop themes (4 built-in)** — Verified against discovery JSON (`themes.json:302-337`) which lists `amoled`, `shadesofpurple`, `oc-2`, `onedarkpro` with `domain: "desktop"`. Files exist in `packages/ui/src/theme/themes/`. Confirmed via `packages/ui/src/theme/default-themes.ts` which imports these 4 themes plus the shared TUI themes. These 4 are NOT imported in `packages/opencode/src/cli/cmd/tui/context/theme.tsx`.

- **Plugin themes — `addTheme()`, `upsertTheme()`, `oc-themes` field** — Verified against:
  - `theme.tsx:177-183` `addTheme()` returns `false` if name exists
  - `theme.tsx:186-196` `upsertTheme()` overrides custom themes, installs to plugins otherwise
  - `shared.ts:238-262` `readPackageThemes()` reads `pkg.json["oc-themes"]`
  - `runtime.ts:286-298` `readThemeFiles()` calls `readPackageThemes()`
  - `runtime.ts:148-163` `createThemeInstaller()` syncs to `path.join(Global.Path.config, "themes")`
  - Confirmed in CLI output: `packages/opencode/src/cli/cmd/plug.ts:119` references `"oc-themes"` for TUI themes.

- **Plugin theme priority order** — Verified against `theme.tsx:136-148` `listThemes()`: `{...DEFAULT_THEMES, ...pluginThemes, ...customThemes}` with `system: systemTheme` appended. Plugin themes override defaults; custom themes override plugins.

- **Theme hierarchy corrections** — Verified against `theme.tsx:483-507` `getCustomThemes()`:
  - Directories collected: `[Global.Path.config, CWD/.opencode, parent/.opencode, ...]`
  - `Filesystem.up()` at `filesystem.ts:207-220` yields CWD first, then parent directories upward
  - `result[name] = ...` overwrite means last-processed (root-most) has highest priority
  - Docs claim CWD has highest priority among custom dirs — **incorrect**; root-most `.opencode/` has highest

- **Theme mode locking** — Verified against:
  - `theme.tsx:386-390` `pin()` sets lock to mode, writes `theme_mode_lock` to KV
  - `theme.tsx:392-398` `free()` clears lock and `theme_mode` from KV, re-applies terminal mode
  - `theme.tsx:400-403` handler guards mode changes with `if (store.lock) return`

- **Optional theme fields** — Verified against:
  - `theme.tsx:232-239` `selectedListItemText` fallback to background color, `_hasSelectedListItemText` flag
  - `theme.tsx:241-246` `backgroundMenu` fallback to `backgroundElement`
  - `theme.tsx:249` `thinkingOpacity` defaults to `0.6`

- **Theme persistence / KV store** — Verified against:
  - `theme.tsx:323` `const active = config.theme ?? kv.get("theme", "opencode")`
  - `theme.tsx:470-475` `set()` method updates store and writes `kv.set("theme", theme)`

- **SIGUSR2 theme refresh** — Verified against `theme.tsx:406-410`: `process.on("SIGUSR2", refresh)` calls `renderer.clearPaletteCache()` and `init()`.

- **Theme variant classification (`hasDark`/`hasLight`)** — Verified against discovery JSON (`themes.json`): 7 TUI themes with `hasDark: true, hasLight: false` (nightowl, nord, osaka-jade, one-dark, opencode, orng, lucent-orng). All other TUI themes have `hasDark: false, hasLight: false`. All 4 desktop themes have `hasDark: true, hasLight: true`.

- **System theme dynamic generation** — Verified against:
  - `theme.tsx:516` `generateSystem()` function
  - `theme.tsx:352-368` `resolveSystemTheme()` fetches palette, calls `generateSystem()`
  - `theme.tsx:627` `generateGrayScale()` with 12-step iteration
  - `theme.tsx:681` `generateMutedTextColor()`
  - `theme.tsx:358-363` fallback: system removed when palette unavailable, active falls to `"opencode"`
  - `theme.tsx:572-573` background set to transparent variable (alpha=0)

- **ANSI 256-color resolution** — Verified against `theme.tsx:258-301`:
  - 0–15: Fixed 16-color palette (`theme.tsx:261-278`)
  - 16–231: 6×6×6 color cube (`theme.tsx:283-290`), formula `val(x) = x === 0 ? 0 : x * 40 + 55`
  - 232–255: Grayscale ramp `gray = (code - 232) * 10 + 8` (`theme.tsx:294-296`)

- **`"none"` and `"transparent"` color values** — Verified against `theme.tsx:203`: both resolve to `RGBA.fromInts(0, 0, 0, 0)`.

- **Color reference resolution** — Verified against `theme.tsx:200-221`:
  - Lookup order: `defs` first, then `theme.theme` keys (`theme.tsx:211`)
  - Circular reference detection at `theme.tsx:207-209` throws error with resolved chain

- **Tips-view.tsx theme count** — Verified against `tips-view.tsx:4` (`const themeCount = Object.keys(DEFAULT_THEMES).length`). Line reference 5 contains the tip string using this count.

- **Search protocol citations present for most undocumented claims** — Sections with citations: Built-in themes coverage (line 57), Desktop themes (line 82), Plugin themes (line 111), Theme mode locking (line 208), Optional theme fields (line 238), Theme persistence (line 274), SIGUSR2 (line 300), Theme variant classification (line 338), ANSI 256-color (line 387). Searched files (`themes.md`, `tui.md`, `ide.md`) are the relevant docs for these topics.

## ⚠️ Partially Correct Claims

- **"The official docs table lists only 10 built-in themes"** — The docs table (`themes.md:23-36`) contains 11 entries including `system`. If `system` is excluded as a dynamic/non-built-in theme, count is 10. The errata is correct in excluding `system` from the "built-in" count, but the statement is ambiguous.

- **"tips-view.tsx:5" line reference** — Errata says `tips-view.tsx:5` for the theme count reporting. The `themeCount` variable is on line 4; line 5 is the `themeTip` string that uses it. Off by 1 line, but the tip at line 5 is what displays to the user. Minor.

- **"Undocumented Feature: `none` and `transparent` Color Values"** — The value `"none"` IS partially documented in `docs/themes.md:117` (`- **No color**: `"none"` - Uses the terminal's default color or transparent`). The `"transparent"` alias is genuinely undocumented. The section text correctly acknowledges `"none"` is documented but the heading implies both are undocumented. Missing search citation for this section.

- **System theme background comment `// RGBA(0,0,0,0)`** — Errata line 368: `background: transparent,  // RGBA(0,0,0,0)`. The `transparent` variable at `theme.tsx:519` is `RGBA.fromValues(bg.r, bg.g, bg.b, 0)` which preserves the terminal background color. The actual RGBA values are the terminal's background colors with alpha=0, not `RGBA(0,0,0,0)`. The effect (transparent background) is correctly described.

## ❌ Incorrect Claims

None identified. All claims are supported by the source code and discovery JSON.

## ⚠️ Potential Inferences

- **Desktop themes UI access** — Errata states "Desktop themes are accessed through the desktop UI settings panel, not through `tui.json` or the `/theme` command." No source code from the desktop app is cited to support this. The errata itself notes "this has not been verified against the desktop app source code." This is a reasonable inference based on the separation of the theme systems but is not verified against source.

- **`hasDark`/`hasLight` classification purpose** — Errata states "This classification likely controls theme filtering or default mode selection in the UI (e.g., which themes appear in dark vs light mode listings)." Uses the word "likely" and acknowledges it is "not exposed to users or documented." This is explicitly speculative — the discovery JSON records the flag values but does not explain their purpose, and no source code is cited for the filtering logic.

## Neutrality Notes

- The errata correctly distinguishes between TUI and desktop theme systems.
- No mixing of `opencode.json`/electron-store/desktop UI settings — the KV store is correctly described as part of the TUI.
- Source line references are accurate to within ±1-2 lines throughout.
- The errata's corrected priority table accurately reflects the actual code behavior in `getCustomThemes()` and `listThemes()`.
