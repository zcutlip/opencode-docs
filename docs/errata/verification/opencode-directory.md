# Errata Verification Report: opencode-directory

## ✅ Verified Claims

### Auto-created Directories and Cache Version-Tracking (Undocumented)
**Source verified:** `packages/opencode/src/global/index.ts:10-26` defines the six XDG-based paths. Lines 31-37 create five directories (`Path.data`, `Path.config`, `Path.state`, `Path.log`, `Path.bin`). Lines 39-55 implement the cache version-tracking mechanism — a `version` file is read, compared against `CACHE_VERSION = "21"`, and if mismatched the entire cache directory is cleared (`readdir` + `rm` for each item) then the new version file is written.

**Doc verification:** `troubleshooting.md:82-93` mentions clearing the cache manually but says nothing about auto-creation at startup or version-tracking. Official docs correctly do not document the auto-creation or version-tracking behavior as the errata claims.

**Search citation:** ✅ `(searched: troubleshooting.md, providers.md, config.md, cli.md — directories referenced but auto-creation and version-tracking not documented)` — citation format present, reasonable breadth for the claim.

**Discovery JSON matches:** The JSON's `autoCreatedFiles` section lists the directories (though with incorrect paths — see ⚠️ section below), and the discovery item for `~/.config/opencode/cache/` at `global/index.ts:41` aligns with the cache mechanism.

### `.opencode/` Excluded from ripgrep/grep Results (Undocumented)
**Source verified:** `packages/opencode/src/file/ripgrep.ts:440` confirmed: `if (file.includes(".opencode")) continue`. This filters any path containing `.opencode` anywhere in its hierarchy from ripgrep directory listings.

**Doc verification:** `tools.md:326-340` covers `.gitignore`-style exclusions and `.ignore` override patterns but makes no mention of the hard-coded `.opencode` exclusion. Searched docs (tools.md, config.md, agents.md, commands.md, skills.md, custom-tools.md, plugins.md) do not contain this information.

**Search citation:** ✅ `(searched: tools.md, config.md, agents.md, commands.md, skills.md, custom-tools.md, plugins.md — not found in any)` — thorough search, 7 relevant files cited.

**Discovery JSON matches:** The exclusions field contains `".opencode/ directories excluded from ripgrep/grep tool results"`.

### `opencode.json` Auto-creation with `$schema` Injection (Undocumented)
**Source verified:** `packages/opencode/src/config/config.ts:369-373` confirmed. Lines 369-370: `if (!data.$schema) { data.$schema = "https://opencode.ai/config.json"`. Lines 371-372: inserts the `$schema` field via regex replacement after the opening `{`, and silently catches write failures.

**Doc verification:** `config.md:11` shows `"$schema": "https://opencode.ai/config.json"` in the example but does not explain auto-injection when absent.

**Search citation:** ✅ `(searched: config.md, agents.md, commands.md — not found in any as auto-injection behavior)` — reasonable breadth.

**Discovery JSON matches:** The `autoCreatedFiles` entry for `opencode.json(c)` with trigger "First load of project config file" and content "$schema injected if absent" matches.

### Plugin Entry Point Resolution Order (Undocumented)
**Source verified:** `packages/opencode/src/plugin/shared.ts:54` defines `INDEX_FILES = ["index.ts", "index.tsx", "index.js", "index.mjs", "index.cjs"]`. `resolveDirectoryIndex` at line 121-126 iterates through this array and returns the first match. The resolution order in the errata matches exactly.

**Local plugins skip npm compatibility checks:** `packages/opencode/src/plugin/loader.ts:106-114` confirmed — there is an explicit comment: "npm plugins can declare which opencode versions they support; file plugins are treated as local development code and skip this compatibility gate." The code restricts `checkPluginCompatibility` to `base.source === "npm"`.

**Doc verification:** `plugins.md:20` says "Files in these directories are automatically loaded at startup" but does not specify entry point resolution or compatibility check behavior.

**Search citation:** ✅ `(searched: plugins.md — mentions "Files in these directories are automatically loaded at startup" (line 20) but does not specify entry point resolution or that npm compatibility checks are skipped)`

**Discovery JSON matches:** The `plugin/ or plugins/` entry at `config/plugin.ts:33` notes "Entry points: index.ts, index.tsx, index.js, index.mjs, index.cjs. Skip npm compatibility checks."

### Subdirectory Depth Support Varies by Directory Type (Undocumented)
**Source verified against each glob pattern:**
- Agents: `{agent,agents}/**/*.md` — `agent.ts:112` (recursive `**`)
- Commands: `{command,commands}/**/*.md` — `command.ts:29` (recursive `**`)
- Skills: `{skill,skills}/**/SKILL.md` — `skill/index.ts:23` (recursive `**`)
- Modes: `{mode,modes}/*.md` — `agent.ts:149` (flat, no `**`)
- Plugins: `{plugin,plugins}/*.{ts,js}` — `plugin.ts:33` (flat, no `**`)
- Tools: `{tool,tools}/*.{js,ts}` — `tool/registry.ts:165` (flat, no `**`)
- Themes: `themes/*.json` — `theme.tsx:496` (flat, no `**`)

All seven patterns confirmed. The table in the errata is accurate.

**Doc verification:** `config.md:53` lists the subdirectory names but does not mention depth behavior. Individual feature pages (agents.md, commands.md, plugins.md, custom-tools.md, themes.md) show file paths at the top level without specifying nesting support.

**Search citation:** ✅ `(searched: config.md, agents.md, commands.md, plugins.md, custom-tools.md, skills.md, themes.md - subdirectory depth not described in any)` — very thorough, all relevant files cited.

**Discovery JSON matches:** Each subdirectory entry in the JSON includes the glob pattern, confirming the depth behavior.

---

## ⚠️ Partially Correct Claims

### Config File Preference (`.jsonc` over `.json`)
**Issue:** The general claim (`.jsonc` takes precedence over `.json`) is correct in outcome, but the specific source code quote and array order are **incorrect**.

**Errata says:** "`ConfigPaths.fileInDirectory` helper returns `[dir/name.jsonc, dir/name.json]` in priority order"

**Actual code** (`packages/opencode/src/config/paths.ts:45-46`):
```typescript
export function fileInDirectory(dir: string, name: string) {
  return [path.join(dir, `${name}.json`), path.join(dir, `${name}.jsonc`)]
}
```
The array order is `[.json, .jsonc]`, **not** `[.jsonc, .json]` as the errata claims. The errata has the order reversed.

**Fabricated comment:** The errata quotes `// Returns [dir/name.json, dir/name.jsonc] — .jsonc preferred` as an inline source comment at line 45. This comment **does not exist** in the actual source code. No such comment appears anywhere in `paths.ts`.

**Why the overall claim is still correct:** The broader config loading mechanism (`ConfigPaths.files` at `paths.ts:12-23`) uses `targets: ["opencode.jsonc", "opencode.json"]` (`.jsonc` first), and `.jsonc` is loaded after `.json` in iteration order, allowing `.jsonc` values to override `.json` values. The errata's general conclusion about `.jsonc` preference is supported by the system design, but the specific function description is wrong.

**Errata says "skip" behavior:** "If OpenCode finds an `opencode.jsonc` file, it will use it and skip `opencode.json` in the same directory" — this overstates. Both files are loaded and merged; `.jsonc` doesn't cause `.json` to be skipped, it just loads after (so its values win for conflicting keys).

**Search citation:** ✅ Correct.

### `modes/` Directory Is Deprecated (Correction)
**Issue:** The claim that `modes/` is deprecated is supported by the discovery JSON but the source code attribution in the errata is misleading.

**Errata quotes:** `// packages/opencode/src/config/agent.ts:149 // Mode definitions. Deprecated — use agents instead.`

**Actual source:** At `agent.ts:149`, there is the glob pattern `{mode,modes}/*.md` inside the `loadMode()` function. There is **no inline comment** saying "Mode definitions. Deprecated — use agents instead." That description comes from the **discovery JSON** (`"description": "Mode definitions. Deprecated — use agents instead.", "deprecated": true`), not from a source code comment. The errata formats it as a source quotation when it isn't one.

**Doc verification:** `modes.md:1-4` states the `mode` config option is deprecated, but continues to document `.opencode/modes/` markdown files as a working feature (lines 83-86, 264-266). `config.md:53` lists `modes/` without deprecation note. The errata's observation that the deprecation is incomplete in the docs is **valid**.

**Inference issue:** "The `modes/` directory may be removed in a future release" — this is speculative inference not directly supported by the source code. The source still has a full `loadMode()` implementation; there are no removal warnings or flags.

### Auto-created Directory Paths (Discovery JSON has incorrect paths)
**Issue:** The errata correctly describes the six directories with their proper XDG base paths:
- `~/.local/share/opencode/` (data)
- `~/.config/opencode/` (config)
- `~/.cache/opencode/` (cache)
- `~/.local/state/opencode/` (state)
- `~/.local/share/opencode/log/` (log)
- `~/.cache/opencode/bin/` (bin)

However, the **discovery JSON's `autoCreatedFiles` section has incorrect paths** — it lists `~/.config/opencode/data/`, `~/.config/opencode/config/`, `~/.config/opencode/cache/`, `~/.config/opencode/state/`, `~/.config/opencode/log/`, `~/.config/opencode/bin/` — all under `~/.config/` when the source code uses distinct XDG directories (`xdgData`, `xdgCache`, `xdgConfig`, `xdgState`). The errata correctly derived the paths from the source code despite the discovery JSON error.

(This is noted for awareness — the errata is not at fault, but the discovery data feeding it had a path inconsistency.)

---

## ❌ Incorrect Claims

### `fileInDirectory` Function Return Order
- **Errata says:** `ConfigPaths.fileInDirectory` returns `[dir/name.jsonc, dir/name.jsonc]` — with `.jsonc` listed first.
- **Actual code** (`paths.ts:45-46`): Returns `[path.join(dir, \`${name}.json\`), path.join(dir, \`${name}.jsonc\`)]` — `.json` is first.
- ❌ **Incorrect.** The array order is reversed from what the errata claims.

### Fabricated Source Comment on `fileInDirectory`
- **Errata says:** `// Returns [dir/name.json, dir/name.jsonc] — .jsonc preferred` appears as a source comment at `paths.ts:45`.
- **Actual code:** No such comment exists in `paths.ts`.
- ❌ **Incorrect.** The comment was fabricated/hallucinated by the writer.

### Fabricated Source Comment on `loadMode` Deprecation
- **Errata says:** `// Mode definitions. Deprecated — use agents instead.` appears as a source comment at `agent.ts:149`.
- **Actual code:** No such comment exists at `agent.ts:149` or anywhere nearby. The `loadMode` function at line 147 has no deprecation comment.
- ❌ **Incorrect.** The description is from the discovery JSON, not from source code. The errata presents it as a direct source quotation.

---

## ⚠️ Potential Inferences

1. **"The `modes/` directory may be removed in a future release"** — Inferred from the deprecation label in the discovery JSON. The source code contains no removal timeline, deprecation warnings, or feature flags for removal. The full `loadMode()` implementation remains active.

2. **"Existing mode definitions still work but produce no deprecation warning at runtime, giving a false sense of permanence"** — Inferred. The errata asserts there's no deprecation warning, which is verifiably true (no such warning exists in the code), but the "false sense of permanence" characterization is editorial.

3. **"New configs should use `.opencode/agents/` instead of `.opencode/modes/`"** — Reasonable inference from the deprecation label, but the source code does not issue this guidance programmatically.

---

## Summary

| Section | Status | Key Issue |
|---------|--------|-----------|
| Auto-created Directories & Cache Version-Tracking | ✅ Verified | Undocumented behavior confirmed |
| `.opencode/` Excluded from ripgrep/grep | ✅ Verified | Undocumented filter confirmed |
| `$schema` Auto-injection | ✅ Verified | Undocumented behavior confirmed |
| Config File Preference (`.jsonc` over `.json`) | ⚠️ Partially correct | General claim valid, but source quote is wrong (array order reversed, fabricated comment) |
| `modes/` Is Deprecated | ⚠️ Partially correct | Deprecation inference is reasonable, but source comment is fabricated |
| Plugin Entry Point Resolution | ✅ Verified | Source code matches claim exactly |
| Subdirectory Depth Support | ✅ Verified | All 7 glob patterns verified against source |

**Two fabricated source comments** were identified — the writer attributed descriptive text from the discovery JSON to source code comments that don't exist:
1. The `// Returns [dir/name.json, dir/name.jsonc] — .jsonc preferred` comment at `paths.ts:45`
2. The `// Mode definitions. Deprecated — use agents instead.` comment at `agent.ts:149`

These are the most significant accuracy issues in the errata.
