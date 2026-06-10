# OpenCode Directory Errata

The `.opencode` directory structure is described at a high level in the config
docs (config.md line 53 lists the recognized subdirectory names), with
individual directories covered in their respective feature pages. However,
several important behaviors — including auto-created directories, search
exclusions, config file auto-generation, and subdirectory depth support — are
missing from the official documentation.

---

## Undocumented: Auto-created Directories and Cache Version-Tracking

On module initialization, OpenCode automatically creates six directories spread across XDG base directories. These are created with `fs.mkdir(..., { recursive: true })` and do not require user intervention.

| Directory | Purpose |
|-----------|---------|
| `~/.config/opencode/` | User configuration data |
| `~/.local/share/opencode/` | Application data (logs live under this) |
| `~/.cache/opencode/` | Cache storage (cleared on version mismatch) |
| `~/.local/state/opencode/` | Runtime state (e.g., Flock locking) |
| `~/.local/share/opencode/log/` | Log output |
| `~/.cache/opencode/bin/` | Binary directory |

The `~/.cache/opencode/` directory has a version-tracking mechanism: a `version` file is written inside it, and if the version changes between releases, the entire cache contents are wiped and rebuilt.

These directories are always created at startup and are not configurable. While the directories themselves are referenced in the official documentation (troubleshooting.md, providers.md, config.md, cli.md), their **auto-creation at startup** and the **cache version-tracking mechanism** are not documented anywhere.

(searched: troubleshooting.md, providers.md, config.md, cli.md — directories referenced but auto-creation and version-tracking not documented)

(source: packages/opencode/src/global/index.ts:10-26, 39-55)

---

## Undocumented: `.opencode/` Excluded from ripgrep/grep Results

The `grep` tool (which uses ripgrep under the hood) explicitly filters out **any file whose path contains `.opencode`**. This is a hard-coded exclusion that applies in addition to `.gitignore` and `.ignore` patterns.

```typescript
// packages/opencode/src/file/ripgrep.ts:440
if (file.includes(".opencode")) continue
```

This means:
- Agent definitions under `.opencode/agents/` will not appear in full-text search results
- Command definitions under `.opencode/commands/` will not appear in search results
- Skill `SKILL.md` files under `.opencode/skills/` will not appear in search results
- Plugin files under `.opencode/plugins/` will not appear in search results
- Custom tool files under `.opencode/tools/` will not appear in search results
- Theme files under `.opencode/themes/` will not appear in search results
- Any file in a path containing `.opencode` anywhere in its hierarchy is invisible to grep

This is a deliberate design choice — `.opencode/` is treated as a configuration directory rather than source code. Users who need to search their `.opencode/` configuration should navigate to those files directly or use bash-level tools like `find` or `rg` directly.

The official docs at tools.md cover `.gitignore`-style exclusions and `.ignore` file overrides (tools.md:326-340), but make no mention of this hard-coded `.opencode` exclusion.

(searched: tools.md, config.md, agents.md, commands.md, skills.md, custom-tools.md, plugins.md — not found in any)

(source: packages/opencode/src/file/ripgrep.ts:440)

---

## Undocumented: `opencode.json` Auto-creation with `$schema` Injection

When OpenCode loads a project configuration file (`opencode.json` or `opencode.jsonc`) for the first time and the file does not contain a `$schema` field, it **automatically injects one** and writes the updated file back to disk.

```typescript
// packages/opencode/src/config/config.ts:369-373
if (!data.$schema) {
  data.$schema = "https://opencode.ai/config.json"
  const updated = text.replace(/^\s*\{/, '{\n  "$schema": "https://opencode.ai/config.json",')
  yield* fs.writeFileString(options.path, updated).pipe(Effect.catch(() => Effect.void))
}
```

The injection is done surgically — it inserts `"$schema": "https://opencode.ai/config.json",` after the opening `{` brace. If the write fails (permission issues), the error is silently swallowed and the config loads normally without it.

This means:
- The `$schema` field appearing in user config files may have been auto-injected, not manually added
- Deleting the `$schema` field will cause it to be re-injected on the next load
- A `.json` file without `$schema` is mutated at load time, which could be surprising when reviewing diffs

The official docs show `$schema` in examples (config.md:11, line 11) as part of the canonical config format, but do not explain that it is auto-injected when absent.

(searched: config.md, agents.md, commands.md — not found in any as auto-injection behavior)

(source: packages/opencode/src/config/config.ts:369-373)

---

## Undocumented: Config File Preference (`.jsonc` over `.json`)

When both `opencode.json` and `opencode.jsonc` exist in the same config directory, OpenCode loads **both** files and merges them, with `.jsonc` values overriding `.json` for conflicting keys. The project-level config loading at `config.ts:534` uses a hardcoded array `["opencode.json", "opencode.jsonc"]` — `.json` is loaded first, then `.jsonc` is loaded second and its values take precedence during merge. The same pattern is used for managed config directories at `config.ts:629`.

This is **not** routed through `ConfigPaths.fileInDirectory`. That helper (which returns `[dir/name.json, dir/name.jsonc]`) is used in other contexts: TUI config loading (`tui.ts:105`), TUI migration (`tui-migrate.ts:136`), and plugin search (`plug.ts:60`, `install.ts:88`). For project-level configs, the filenames are hardcoded directly.

This follows the same merge model described at config.md:31: "Configuration files are merged together, not replaced. [...] Later configs override earlier ones only for conflicting keys. Non-conflicting settings from all configs are preserved." Since `.jsonc` is loaded after `.json`, it acts as the "later" config.

Practical implications:

- Migrating from `.json` to `.jsonc` — you should delete the old `.json` file to avoid confusion, since both remain active
- A stale `.json` alongside a newer `.jsonc` still contributes non-conflicting settings, which can be surprising when debugging

The official docs at config.md:7 state that "OpenCode supports both JSON and JSONC formats" but do not specify the precedence when both formats are present in the same directory.

(searched: config.md — mentions both formats but not precedence behavior)

(source: packages/opencode/src/config/config.ts:534, packages/opencode/src/config/config.ts:629)

---

## Corrections: `modes/` and `mode` Config Option — Deprecation Scope Is Narrower Than Suggested

The official modes.md page has a caution (line 2-3) stating that the `mode` **config option** is deprecated in favor of `agent`, but continues to document `.opencode/modes/` markdown files as a fully active feature (e.g., lines 83-86, 264-266). The config.md page at line 53 lists `modes/` as a valid `.opencode` subdirectory without any deprecation note.

The source code contains a full `loadMode()` implementation (`{mode,modes}/*.md` glob, lines 147-180 of `agent.ts`), identical in structure to `load()`, with **no deprecation markers, no removal warnings, and no feature flags**. The comment "Mode definitions. Deprecated — use agents instead." does not exist in the source — the deprecation comments in this file only apply to the `tools` and `maxSteps` fields.

```
// Actual source: loadMode() at agent.ts:147 — no deprecation
export async function loadMode(dir: string) {
  for (const item of await Glob.scan("{mode,modes}/*.md", {
    // No deprecation markers
```

This means:
- The `mode` config option is deprecated per the modes.md docs, but the `.opencode/modes/` directory itself has **no deprecation markers in the source code**
- `loadMode()` is a fully functional function called alongside `load()` during module initialization
- There is no removal timeline or deprecation warning for the directory in the source

The official docs should clarify that the deprecation applies to the **config option only**, not the `.opencode/modes/` directory, or add source-level deprecation if that is the intent.

(searched: config.md, modes.md — config.md lists modes/ without deprecation, modes.md deprecates the option only)

(source: packages/opencode/src/config/agent.ts:147-180)

---

## Undocumented: Plugin Entry Point Resolution Order

When loading local plugins from `.opencode/plugins/` or `~/.config/opencode/plugins/`, OpenCode resolves entry points in a specific order. Both individual files and directory-based plugins are supported:

For **single-file plugins**, any `.ts` or `.js` file at the top level of the plugins directory is loaded directly.

For **directory-based plugins** (a subdirectory with an index file), the entry point resolution order is:
1. `index.ts`
2. `index.tsx`
3. `index.js`
4. `index.mjs`
5. `index.cjs`

```
.opencode/plugins/
├── greet.ts                  ✓ loaded (single file)
├── database/
│   ├── index.ts              ✓ loaded (directory entry point)
│   ├── schema.ts             ✓ loaded (sidecar file)
│   └── migrations/
│       └── 001.sql           not loaded (not a plugin file)
└── helpers/
    ├── package.json          ✓ provides dependencies
    └── index.mjs             ✓ loaded (entry point, 4th priority)
```

The entry point resolution happens in the plugin loader and determines which file is treated as the module root for directory-style plugins.

Additionally, **local plugins skip npm compatibility checks** that npm-installed plugins go through. This means local plugins can use `@opencode-ai/plugin` peer dependencies without version matching — they are assumed to be compatible with the current OpenCode version.

(searched: plugins.md — mentions "Files in these directories are automatically loaded at startup" (line 20) but does not specify entry point resolution or that npm compatibility checks are skipped)

(source: packages/opencode/src/config/plugin.ts:33)

---

## Undocumented: Subdirectory Depth Support Varies by Directory Type

OpenCode uses glob patterns to scan each `.opencode` subdirectory, and these patterns differ significantly in whether they support nested subdirectories:

| Directory | Glob Pattern | Supports Subdirectories? |
|-----------|-------------|------------------------|
| `agents/` | `{agent,agents}/**/*.md` | **Yes** (`**` recursive) |
| `commands/` | `{command,commands}/**/*.md` | **Yes** (`**` recursive) |
| `skills/` | `{skill,skills}/**/SKILL.md` | **Yes** (`**` recursive) |
| `modes/` | `{mode,modes}/*.md` | **No** (flat only) |
| `plugins/` | `{plugin,plugins}/*.{ts,js}` | **No** (flat only) |
| `tools/` | `{tool,tools}/*.{js,ts}` | **No** (flat only) |
| `themes/` | `themes/*.json` | **No** (flat only) |

For example, agents can be organized into subdirectories:
```
.opencode/agents/
├── review.md                    ✓ loaded
├── security/
│   ├── audit.md                 ✓ loaded (nested)
│   └── sast.md                  ✓ loaded (nested)
└── code-quality/
    └── lint.md                  ✓ loaded (nested)
```

But plugins only load from the top level:
```
.opencode/plugins/
├── my-plugin.ts                 ✓ loaded
└── experimental/
    └── new-thing.ts             ✗ NOT loaded (flat only)
```

The official docs at config.md line 53 list the subdirectory names but do not mention this depth behavior. Individual feature pages (agents.md, commands.md, plugins.md, custom-tools.md, themes.md) show file paths at the top level without specifying that nesting is only supported for agents, commands, and skills.

(searched: config.md, agents.md, commands.md, plugins.md, custom-tools.md, skills.md, themes.md - subdirectory depth not described in any)

(source: packages/opencode/src/config/agent.ts:112, packages/opencode/src/config/command.ts:29, packages/opencode/src/config/plugin.ts:33, packages/opencode/src/tool/registry.ts:165, packages/opencode/src/cli/cmd/tui/context/theme.tsx:496, packages/opencode/src/config/agent.ts:149, packages/opencode/src/skill/index.ts:23)
