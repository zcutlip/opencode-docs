# AGENTS.md / Instruction Files Errata

This errata covers the AGENTS.md instruction file system, its discovery behavior, environment variable controls, and how instruction files are assembled into the system prompt. The relevant official docs are `rules.md`, `config.md`, `cli.md`, and `agents.md`.

---

## Undocumented Environment Variable: `OPENCODE_DISABLE_PROJECT_CONFIG`

Setting `OPENCODE_DISABLE_PROJECT_CONFIG` disables **all** project-level config loading, including:

- `opencode.json` / `opencode.jsonc` in the project root
- `.opencode/` directory contents (agents, commands, modes, plugins, skills)
- `AGENTS.md` / `CLAUDE.md` project-level instruction files

Only global config (`~/.config/opencode/`) and managed settings survive. This is useful for debugging config loading issues or testing global-only setups.

```bash
export OPENCODE_DISABLE_PROJECT_CONFIG=1
opencode run "What configs are active?"
```

This env var is not listed in the CLI environment variables table (cli.md:552–578) and is not mentioned in `rules.md`, `agents.md`, `config.md`, or `modes.md`.

(source: packages/opencode/src/flag/flag.ts:89; searched: rules.md, agents.md, config.md, cli.md, modes.md — not found in any)

---

## Undocumented: Instruction File Assembly Behavior

When multiple instruction files are loaded (e.g., from `AGENTS.md`, `CLAUDE.md`, the `instructions` config array, and `~/.config/opencode/AGENTS.md`), the system prompt assembles them without any merging or deduplication. Each file becomes a separate instruction block, prefixed with a file path header.

This means the model sees something like:

```
Instructions from: AGENTS.md
<contents of AGENTS.md>

Instructions from: ~/.config/opencode/AGENTS.md
<contents of global AGENTS.md>

Instructions from: docs/guidelines.md
<contents of guidelines.md>
```

**Behavioral implications:**
- Duplicate instructions across files are **not** collapsed — the model sees every occurrence
- Conflicting instructions are **not** resolved by precedence; the model must reconcile them
- File paths are always included, which means the model knows the origin of each instruction block

This assembly behavior is not described in any of the official docs, though the features that feed into it (AGENTS.md locations, `instructions` config array) are documented individually.

(source: packages/opencode/src/session/prompt.ts:1482; searched: rules.md, agents.md, config.md — not found in any)

---

## Undocumented: `OPENCODE_CONFIG_DIR` Affects AGENTS.md and Instruction Resolution

The docs describe `OPENCODE_CONFIG_DIR` as a way to override the config directory for "agents, commands, modes, and plugins just like the standard `.opencode` directory" (config.md:135–138). However, the env var also affects:

- **AGENTS.md discovery** — The directory is searched for `AGENTS.md` as an instruction file source
- **Relative instruction path resolution** — When `OPENCODE_DISABLE_PROJECT_CONFIG` is also set, paths in the `instructions` array that are relative to the config directory resolve relative to this custom directory. Under normal conditions (without `OPENCODE_DISABLE_PROJECT_CONFIG`), relative instructions resolve using the session's context directory (`ctx.directory`).

```bash
export OPENCODE_CONFIG_DIR=/path/to/custom-config
# /path/to/custom-config/AGENTS.md will now be discovered
# {file:./prompts/build.txt} resolves relative to /path/to/custom-config/
```

This means `OPENCODE_CONFIG_DIR` is a more fundamental override than the docs suggest — it changes where the entire instruction hierarchy is resolved from, not just where sub-config directories like `agents/` are found.

(source: packages/opencode/src/flag/flag.ts:95; searched: rules.md, agents.md, config.md — only mentions agents/commands/modes/plugins, not AGENTS.md or instruction resolution)

---

## Undocumented: Glob Upward Walk for `instructions` Array

The `instructions` config array supports glob patterns (e.g., `.cursor/rules/*.md`, `packages/*/AGENTS.md`). The resolution uses a **walk-up** strategy (`globUp`): starting from the session's context directory (typically the current working directory), it walks upward to the git worktree root, matching glob patterns at each level.

This is different from simple relative path resolution — a glob like `.cursor/rules/*.md` in a nested project directory won't just match from the current directory; it searches up the tree.

```json
{
  "instructions": ["packages/*/AGENTS.md"]
}
```

This pattern matches `packages/*/AGENTS.md` in the config directory, its parent, grandparent, etc., up to the git worktree root. This behavior is not documented in the `instructions` section of `rules.md` or `config.md`.

(source: packages/opencode/src/util/filesystem.ts:222; searched: rules.md, config.md — not found in any)

---

## Corrections: `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` Scope

Official docs state that `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` does the following:

> `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` — "Disable reading `~/.claude/CLAUDE.md`" (cli.md:569)
>
> `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT=1 # Disable only ~/.claude/CLAUDE.md` (rules.md:84)

The actual behavior is broader and operates at two distinct levels:

1. **System prompt injection** — Excludes CLAUDE.md content from being injected into the system prompt (source: packages/opencode/src/flag/flag.ts:48)
2. **Instruction discovery fallback** — Disables CLAUDE.md as a fallback when AGENTS.md is not found (source: packages/opencode/src/session/instruction.ts:19)

The docs' phrasing "Disable reading" and "Disable only" implies a single, straightforward on-off switch for the file. In practice, this env var affects the CLAUDE.md in **any** location (not just `~/.claude/`), operating on the concept of excluding it from the system prompt rather than preventing file reads entirely:

| Env var | Discovery fallback disabled | Prompt injection excluded |
|---------|---------------------------|--------------------------|
| `OPENCODE_DISABLE_CLAUDE_CODE` | Yes | Yes |
| `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` | Yes | Yes |
| `OPENCODE_DISABLE_CLAUDE_CODE_SKILLS` | No | No (skills only) |

Note: `OPENCODE_DISABLE_CLAUDE_CODE` and `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` produce identical behavior — `Flag.OPENCODE_DISABLE_CLAUDE_CODE` is defined as `OPENCODE_DISABLE_CLAUDE_CODE || truthy("OPENCODE_DISABLE_CLAUDE_CODE_PROMPT")` in flag.ts, and only `Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` is ever checked by the rest of the system (instruction.ts:19,29). Setting either env var has the same effect.

Both env vars converge to identical behavior — they disable the CLAUDE.md fallback at instruction discovery time. There is no differentiation between them in practice since only `Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` is ever checked by the system. Both are more restrictive than the docs' "reading" description suggests.

(source: packages/opencode/src/session/instruction.ts:19, packages/opencode/src/flag/flag.ts:48)
