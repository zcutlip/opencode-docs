# Errata Verification Report: opencode-directory

## ✅ Verified Claims

- **Auto-created XDG directories on startup** — Verified against `packages/opencode/src/global/index.ts:10-26, 31-37`. Five `fs.mkdir(..., { recursive: true })` calls create `data`, `config`, `state`, `log`, `bin` paths. The `cache` parent directory is created implicitly as a side-effect of `mkdir(Path.bin)` due to `recursive: true` (Path.bin = `path.join(cache, "bin")`). The errata's table correctly uses XDG paths (correcting the discovery JSON which erroneously listed all under `~/.config/opencode/`).

- **Cache version-tracking mechanism** — Verified against `global/index.ts:39-56`. `CACHE_VERSION = "21"` constant, version file read/write at `Path.cache/version`, and full cache wipe on version mismatch.

- **`.opencode/` excluded from ripgrep/grep results** — Verified against `packages/opencode/src/file/ripgrep.ts:440`: `if (file.includes(".opencode")) continue`. Confirmed absent from official docs: tools.md:326-340 covers `.gitignore` and `.ignore` patterns but never mentions a hard-coded `.opencode` exclusion. Searched 7 relevant docs (tools.md, config.md, agents.md, commands.md, skills.md, custom-tools.md, plugins.md) — not found in any.

- **`$schema` auto-injection at load time** — Verified against `packages/opencode/src/config/config.ts:369-373`. The code checks `if (!data.$schema)`, assigns the URL in memory, then surgically inserts it after the opening brace with a regex `text.replace(/^\s*\{/, ...)`. Write failures are silently swallowed (`Effect.catch(() => Effect.void)`). Config.md line 11 shows `$schema` as part of example configs but does not document the auto-injection behavior.

- **Config file preference: `.jsonc` overrides `.json`** — Verified against `packages/opencode/src/config/paths.ts:45-47`. `fileInDirectory()` returns `[dir/name.json, dir/name.jsonc]`. The `.opencode` directory loop at config.ts:534-535 hardcodes `["opencode.json", "opencode.jsonc"]`. Since configs merge in load order and later files override earlier ones for conflicting keys, `.jsonc` wins. Config.md line 7 states "OpenCode supports both JSON and JSONC formats" but does not specify precedence when both exist.

- **`modes/` directory has no deprecation markers in source** — Verified against `packages/opencode/src/config/agent.ts:147-180`. The `loadMode()` function contains zero deprecation annotations — no `@deprecated`, no removal warnings, no feature flags. The only deprecation markers in the file are for `tools` field (line 34) and `maxSteps` (line 49). The function is actively called at config.ts:571 alongside `ConfigAgent.load(dir)`. Modes.md lines 1-3 deprecate the `mode` config option only, while lines 83-86, 264-266 continue documenting `.opencode/modes/` markdown files without deprecation.

- **Plugin entry point resolution order** — Verified against `packages/opencode/src/plugin/shared.ts:54, 121-126`. `INDEX_FILES` constant is `["index.ts", "index.tsx", "index.js", "index.mjs", "index.cjs"]` (exact order matches errata). Local plugins skip npm compatibility checks verified at `packages/opencode/src/plugin/loader.ts:108`: `if (base.source === "npm")` gates the compatibility check. Plugins.md line 20 states "Files in these directories are automatically loaded at startup" but does not specify entry point resolution or that npm checks are skipped.

- **Subdirectory depth support per directory type** — All 7 glob patterns verified:
  - `agents/`: `{agent,agents}/**/*.md` — agent.ts:112 ✅ recursive
  - `commands/`: `{command,commands}/**/*.md` — command.ts:29 ✅ recursive
  - `skills/`: `{skill,skills}/**/SKILL.md` — skill/index.ts:23 ✅ recursive
  - `modes/`: `{mode,modes}/*.md` — agent.ts:149 ✅ flat only
  - `plugins/`: `{plugin,plugins}/*.{ts,js}` — plugin.ts:33 ✅ flat only
  - `tools/`: `{tool,tools}/*.{js,ts}` — tool/registry.ts:165 ✅ flat only
  - `themes/`: `themes/*.json` — theme.tsx:496 ✅ flat only
  - None of these depth behaviors are described in config.md line 53 (which simply lists subdirectory names) or in the individual feature pages.

## ⚠️ Partially Correct Claims

None identified.

## ❌ Incorrect Claims

None identified.

## ✅ Source References Verified

| Claim | Reference | Status |
|-------|-----------|--------|
| Auto-created dirs | `global/index.ts:10-26, 39-55` | ✅ lines 10-26: path definitions; lines 31-37: mkdir calls; lines 39-56: cache version tracking |
| grep exclusion | `ripgrep.ts:440` | ✅ `if (file.includes(".opencode")) continue` |
| $schema injection | `config.ts:369-373` | ✅ exact injection logic |
| jsonc over json | `paths.ts:45` | ✅ `fileInDirectory` returns `[.json, .jsonc]` |
| modes deprecation | `agent.ts:147-180` | ✅ `loadMode()` has no deprecation markers |
| Plugin entry point | `plugin.ts:33` | ✅ glob scan for top-level files (entry resolution in shared.ts) |
| Subdirectory depth | Multiple (agent.ts:112, command.ts:29, plugin.ts:33, tool/registry.ts:165, theme.tsx:496, agent.ts:149, skill/index.ts:23) | ✅ All 7 glob patterns match |

## ⚠️ Potential Inferences

None detected. All claims are directly supported by source code or explicit documentation. The errata does not speculate beyond code evidence.

## 📋 Doc Search Protocol Audit

| Claim | Searched docs | Citation format | Breadth | Accuracy |
|-------|--------------|-----------------|---------|----------|
| Auto-created dirs | troubleshooting.md, providers.md, config.md, cli.md | ✅ `(searched: ...)` | ✅ Reasonable | ✅ Feature genuinely absent |
| grep exclusion | tools.md, config.md, agents.md, commands.md, skills.md, custom-tools.md, plugins.md | ✅ `(searched: ...)` | ✅ Thorough (7 files) | ✅ Feature genuinely absent |
| $schema injection | config.md, agents.md, commands.md | ✅ `(searched: ...)` | ✅ Adequate | ✅ Auto-injection absent |
| jsonc over json | config.md | ✅ `(searched: ...)` | ✅ Adequate | ✅ Precedence behavior absent |
| modes deprecation | config.md, modes.md | ✅ `(searched: ...)` | ✅ Adequate | ✅ Claim verified |
| Plugin entry point | plugins.md | ✅ `(searched: ...)` | ✅ Adequate | ✅ Entry resolution absent |
| Subdirectory depth | config.md, agents.md, commands.md, plugins.md, custom-tools.md, skills.md, themes.md | ✅ `(searched: ...)` | ✅ Thorough (7 files) | ✅ Depth behavior absent |

All searches include the mandatory `(searched: ...)` citation format. Breadth is adequate in all cases. Independent grep verification confirms the claimed features are genuinely absent from official documentation.

## ✅ Neutrality

- No revisions suggested to the errata
- No sections rewritten or missing features added
- All findings reported as direct quotes from source code and official docs
- Ambiguity noted where applicable (none found)
