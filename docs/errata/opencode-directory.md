# OpenCode Directory Errata

The `.opencode` directory structure is described at a high level in the config docs (config.md line 53 lists the recognized subdirectory names), with individual directories covered in their respective feature pages. However, several important behaviors — including auto-created directories, search exclusions, config file auto-generation, and subdirectory depth support — are missing from the official documentation.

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
