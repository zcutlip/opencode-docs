# OpenCode Directory Errata

The `.opencode` directory structure is described at a high level in the config
docs (config.md line 53 lists the recognized subdirectory names), with
individual directories covered in their respective feature pages. However,
several important behaviors — including auto-created directories, config file
auto-generation, and subdirectory depth support — are missing from the official
documentation.

---

## Undocumented: Auto-created Directories

On module initialization, OpenCode automatically creates eight directories spread across XDG base directories plus a temporary directory. These are created with `fs.mkdir(..., { recursive: true })` and do not require user intervention.

| Directory | Purpose |
|-----------|---------|
| `~/.config/opencode/` | User configuration data |
| `~/.local/share/opencode/` | Application data (logs, repos live under this) |
| `~/.cache/opencode/` | Cache storage |
| `~/.local/state/opencode/` | Runtime state (e.g., Flock locking) |
| `~/.local/share/opencode/log/` | Log output |
| `~/.cache/opencode/bin/` | Binary directory |
| `<tmpdir>/opencode/` | Temporary files (uses `os.tmpdir()`) |
| `~/.local/share/opencode/repos/` | Git clone cache (managed repos for Scout agent) |

These directories are always created at startup and are not configurable. While the directories themselves are referenced in the official documentation (troubleshooting.md, providers.md, config.md, cli.md), their **auto-creation at startup** is not documented anywhere.

(searched: troubleshooting.md, providers.md, config.md, cli.md — directories referenced but auto-creation not documented)

(source: packages/core/src/global.ts:17-28 for path definitions)

---

## Undocumented: `OPENCODE_PERMISSION` Env Var — Eleventh Config Override Layer

The `OPENCODE_PERMISSION` environment variable is a JSON string that provides a final override layer for permissions, applied **after all other config sources** have been merged, including macOS managed preferences.

```bash
export OPENCODE_PERMISSION='{"edit":"deny","bash":"ask"}'
```

At source line 544-550 of `config.ts`, the parsed JSON is deep-merged into `result.permission`:

```typescript
// packages/opencode/src/config/config.ts:544-550
if (Flag.OPENCODE_PERMISSION) {
  try {
    result.permission = mergeDeep(result.permission ?? {}, JSON.parse(Flag.OPENCODE_PERMISSION))
  } catch (err) {
    yield* Effect.logWarning("OPENCODE_PERMISSION contains invalid JSON, skipping", { err })
  }
}
```

Key behaviors:
- Invalid JSON is silently skipped (logged as a warning, no crash)
- Uses `mergeDeep`, so individual permission keys can be overridden without affecting others
- Applied after macOS managed preferences, making it the **highest precedence** permission source
- Only affects the `permission` field — other config keys are not overridable via this env var

The official docs at config.md list 8 config loading steps (lines 41-48) but omit this env var entirely, as well as the remote account/org config source (see below).

(searched: config.md, permissions.md — not found in either)

(source: packages/opencode/src/config/config.ts:544-550)

---

## Undocumented: Remote Account/Org Config — Missing Config Loading Step

When the user is authenticated with an account that has an active organization, OpenCode fetches organization-level configuration from the account API and merges it into the config stack. This happens **after** `OPENCODE_CONFIG_CONTENT` and **before** managed system config.

The relevant source (lines 477-513 of config.ts):

```typescript
// packages/opencode/src/config/config.ts:480-503
if (activeAccount?.active_org_id) {
  // ...
  if (Option.isSome(configOpt)) {
    const source = `${url}/api/config`
    const next = yield* loadConfig(JSON.stringify(configOpt.value), { dir, source })
    // ...
    yield* merge(source, next, "global")
  }
}
```

Key behaviors:
- Only applies when an active organization is set on the account
- Fetched via HTTP from the account endpoint
- Merged with `"global"` scope, so project-level configs can override it
- Providers defined in org config are marked as "console-managed" (`consoleManagedProviders` set)
- If the fetch fails, the error is silently caught and logged as debug-only

The official config loading order at config.md:41-48 does not list this step at all, nor does it document org-level configuration as a config source.

(searched: config.md, providers.md, enterprise.md — not found in any)

(source: packages/opencode/src/config/config.ts:477-513)

---

## Corrections: Config Loading Order — Docs Omit Two Steps

The official docs at config.md:41-48 list 8 config loading steps. The source code at config.ts implements **10 distinct merge points**:

| # | Source (per source code) | Documented? |
|---|--------------------------|-------------|
| 1 | Well-known remote configs (`.well-known/opencode`) | ✅ Step 1 |
| 2 | Global config (`~/.config/opencode/`) | ✅ Step 2 |
| 3 | `OPENCODE_CONFIG` env var | ✅ Step 3 |
| 4 | Project config (`opencode.json`/`opencode.jsonc`) | ✅ Step 4 |
| 5 | `.opencode/` directories (agents, commands, plugins, modes) | ✅ Step 5 |
| 6 | `OPENCODE_CONFIG_CONTENT` env var | ✅ Step 6 |
| 7 | Remote account/org config (API fetch) | ❌ Missing |
| 8 | Managed system config (`/Library/Application Support/opencode/` on macOS) | ✅ Step 7 |
| 9 | macOS managed preferences (`.mobileconfig` via MDM) | ✅ Step 8 |
| 10 | `OPENCODE_PERMISSION` env var | ❌ Missing |

(source: packages/opencode/src/config/config.ts:355-550)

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

When both `opencode.json` and `opencode.jsonc` exist in the same config directory, OpenCode loads **both** files and merges them, with `.jsonc` values overriding `.json` for conflicting keys. The `.opencode/` directory config loading at `config.ts:425` uses a hardcoded array `["opencode.json", "opencode.jsonc"]` — `.json` is loaded first, then `.jsonc` is loaded second and its values take precedence during merge. The same pattern is used for managed config directories at `config.ts:517`.

This is **not** routed through `ConfigPaths.fileInDirectory`. That helper (which returns `[dir/name.json, dir/name.jsonc]`) is used in other contexts: TUI config loading (`tui.ts:105`), TUI migration (`tui-migrate.ts:136`), and plugin search (`plug.ts:60`, `install.ts:88`). For project-level configs, the filenames are hardcoded directly.

This follows the same merge model described at config.md:31: "Configuration files are merged together, not replaced. [...] Later configs override earlier ones only for conflicting keys. Non-conflicting settings from all configs are preserved." Since `.jsonc` is loaded after `.json`, it acts as the "later" config.

Practical implications:

- Migrating from `.json` to `.jsonc` — you should delete the old `.json` file to avoid confusion, since both remain active
- A stale `.json` alongside a newer `.jsonc` still contributes non-conflicting settings, which can be surprising when debugging

The official docs at config.md:7 state that "OpenCode supports both JSON and JSONC formats" but do not specify the precedence when both formats are present in the same directory.

(searched: config.md — mentions both formats but not precedence behavior)

(source: packages/opencode/src/config/config.ts:425, packages/opencode/src/config/config.ts:517)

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

(source: packages/opencode/src/config/agent.ts:13, packages/opencode/src/config/agent.ts:36, packages/opencode/src/config/command.ts:15, packages/opencode/src/config/plugin.ts:21, packages/opencode/src/tool/registry.ts:165, packages/opencode/src/skill/index.ts:24)

---

## Corrections: `modes/` Directory — Listed but Not Marked Deprecated

The official docs at config.md:53 list `modes/` (and `mode/`) as a valid `.opencode/` subdirectory alongside `agents/`, `commands/`, `plugins/`, etc. However, the modes directory is **deprecated** in favor of the agents system (source: `packages/opencode/src/config/agent.ts:36`, discovery JSON metadata).

Modes are still loaded for backwards compatibility, but the loading behavior differs from agents in two ways:

1. **Non-recursive scanning** — Modes use `{mode,modes}/*.md` (flat, one level deep), while agents use `{agent,agents}/**/*.md` (recursive, supports nesting).
2. **Auto-converted to primary agents** — At `config.ts:536-543`, every mode definition loaded from `mode/` or `modes/` is automatically converted into a primary agent entry:

   ```typescript
   // packages/opencode/src/config/config.ts:536-543
   for (const [name, mode] of Object.entries(result.mode ?? {})) {
     result.agent = mergeDeep(result.agent ?? {}, {
       [name]: {
         ...mode,
         mode: "primary" as const,
       },
     })
   }
   ```

**Practical implications:**

- If you place an agent definition in `modes/`, it becomes a primary agent — you cannot define subagents via the modes directory
- The modes directory exists purely for migration from the older mode system to the agents system
- New agent definitions should go in `agents/` or `~/.config/opencode/agents/`, not `modes/`
- Existing `modes/` files will continue to work but should be migrated to `agents/` for full control over agent type (primary vs subagent)

(searched: agents.md, config.md — `modes/` listed as a valid directory but deprecation not mentioned)

(source: packages/opencode/src/config/agent.ts:34-58, packages/opencode/src/config/config.ts:536-543)
