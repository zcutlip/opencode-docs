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

(source: packages/core/src/flag/flag.ts:54; searched: rules.md, agents.md, config.md, cli.md, modes.md — not found in any)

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

**System prompt assembly order:**

The full system prompt is assembled in this specific order (prompt.ts:1366):

```js
const system = [
  ...env,
  ...instructions,
  ...(mcpInstructions ? [mcpInstructions] : []),
  ...(skills ? [skills] : []),
]
```

1. **Environment info** — model name, working directory, git worktree, platform, date (system.ts:58-74)
2. **Instructions** — all instruction files from AGENTS.md, CLAUDE.md, CONTEXT.md, and the `instructions` config array
3. **MCP instructions** (if any) — MCP server tool descriptions
4. **Skills** (if available and not disabled by permissions) — available skill descriptions in verbose format

This means user-provided instruction files appear **before** MCP instructions and skills in the system prompt. Skills and MCP instructions can override or contextualize the same information, since they appear later. Environment information (model name, working directory, platform) is prepended before any user content.

This assembly behavior is not described in any of the official docs, though the features that feed into it (AGENTS.md locations, `instructions` config array) are documented individually.

(source: packages/opencode/src/session/prompt.ts:1366-1371, system.ts:58-74; searched: rules.md, agents.md, config.md — not found in any)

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

(source: packages/core/src/flag/flag.ts:63; searched: rules.md, agents.md, config.md — only mentions agents/commands/modes/plugins, not AGENTS.md or instruction resolution)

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

(source: packages/opencode/src/util/filesystem.ts:228; searched: rules.md, config.md — not found in any)

---

## Corrections: `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` Scope

Official docs state that `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` does the following:

> `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` — "Disable reading `~/.claude/CLAUDE.md`" (cli.md:569)
>
> `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT=1 # Disable only ~/.claude/CLAUDE.md` (rules.md:84)

The actual behavior is broader and operates at two distinct levels:

1. **System prompt injection** — Excludes CLAUDE.md content from being injected into the system prompt (source: packages/opencode/src/effect/runtime-flags.ts:23-30)
2. **Instruction discovery fallback** — Disables CLAUDE.md as a fallback when AGENTS.md is not found (source: packages/opencode/src/session/instruction.ts:62-66)

The docs' phrasing "Disable reading" and "Disable only" implies a single, straightforward on-off switch for the file. In practice, this env var affects the CLAUDE.md in **any** location (not just `~/.claude/`), operating on the concept of excluding it from the system prompt rather than preventing file reads entirely:

| Env var | Discovery fallback disabled | Prompt injection excluded |
|---------|---------------------------|--------------------------|
| `OPENCODE_DISABLE_CLAUDE_CODE` | Yes | Yes |
| `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` | Yes | Yes |
| `OPENCODE_DISABLE_CLAUDE_CODE_SKILLS` | No | No (skills only) |

Note: `OPENCODE_DISABLE_CLAUDE_CODE` and `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` produce identical behavior — `disableClaudeCodePrompt` in runtime-flags.ts is defined as `flags.broad || flags.direct`, where `broad` reads `OPENCODE_DISABLE_CLAUDE_CODE` and `direct` reads `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT`. Either env var produces the same effect: they disable CLAUDE.md at both the instruction discovery level and the skill loading level.

Both env vars converge to identical behavior — they disable the CLAUDE.md fallback at instruction discovery time. There is no differentiation between them in practice since only `Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` is ever checked by the system. Both are more restrictive than the docs' "reading" description suggests.

(source: packages/opencode/src/session/instruction.ts:62-66, packages/opencode/src/effect/runtime-flags.ts:23-30)

---

## Undocumented: `CONTEXT.md` File Discovery

The source code includes `CONTEXT.md` as a deprecated fallback file in the project-level instruction discovery array:

```js
const instructionFiles = [
  "AGENTS.md",
  ...(!flags.disableClaudeCodePrompt ? ["CLAUDE.md"] : []),
  "CONTEXT.md", // deprecated
]
```

If a `CONTEXT.md` file exists in the project directory, it will be discovered as the **last** fallback after `AGENTS.md` and `CLAUDE.md`. Unlike `CLAUDE.md`, there is no environment variable to disable `CONTEXT.md` — it is unconditionally included in the search. If `AGENTS.md` and `CLAUDE.md` are both absent but `CONTEXT.md` exists, the latter will be loaded.

This file is not mentioned in any official documentation. No reference to `CONTEXT.md` appears in `rules.md`, `agents.md`, `config.md`, or `modes.md`. The `// deprecated` comment suggests it is a legacy feature retained for backwards compatibility, but it remains active and discoverable.

(source: packages/opencode/src/session/instruction.ts:64-68; searched: rules.md, agents.md, config.md, modes.md — not found in any)

---

## Undocumented: First-Match-Wins Discovery vs All-Matches Config Instructions

The instruction file discovery system uses two different matching strategies depending on the source:

| Source | Strategy | Behavior |
|--------|----------|----------|
| Project-level FILES (`AGENTS.md`, `CLAUDE.md`, `CONTEXT.md`) | Type-first, all-ancestors | Checks file types in priority order (AGENTS.md > CLAUDE.md > CONTEXT.md); for the winning type, **collects ALL ancestor-level matches** via `findUp()` |
| Global files (`OPENCODE_CONFIG_DIR`, `~/.config/opencode/`, `~/.claude/`) | First-match-wins | Checks paths in order; breaks after finding the **first existing** file |
| `config.instructions` array | All-matches | Collects **every** matching file from all ancestor directories via `globUp` |

For the project-level search, the first-match-wins logic applies to **file type selection**, not to ancestor depth. The system checks types in order: `AGENTS.md` first, then `CLAUDE.md`, then `CONTEXT.md`. Once a type wins, `findUp()` collects **every** match at all ancestor levels. So if an `AGENTS.md` exists in both `/project/` and `/project/subdir/`, both are loaded — not just the closest one.

For global files, the actual precedence order is:
1. `OPENCODE_CONFIG_DIR/AGENTS.md` (if `OPENCODE_CONFIG_DIR` is set)
2. `~/.config/opencode/AGENTS.md`
3. `~/.claude/CLAUDE.md` (if not disabled by env var)

Only the first existing file from this list is loaded — the rest are skipped.

For `config.instructions`, all glob-matching files at all ancestor levels are included. A glob like `packages/*/AGENTS.md` can match multiple files across different subdirectories of the project, and all of them will be added to the system prompt.

This behavioral asymmetry is not documented in `rules.md` or `config.md`.

(source: packages/opencode/src/session/instruction.ts:110–153; searched: rules.md, config.md — not found in any)

---

## Undocumented: Instruction Sidecar Attachment on File Reads

When the model reads a file during a conversation using the Read tool, OpenCode automatically walks upward from that file's directory and attaches nearby instruction files (AGENTS.md, CLAUDE.md, CONTEXT.md) as transient instruction blocks — even if those files were not part of the initial system prompt.

This is implemented in the `resolve()` function (instruction.ts:179–221). The algorithm:

1. When a file is read, the system walks from the file's directory **upward** to the project root (git worktree root)
2. At each ancestor directory, it checks for `AGENTS.md`, `CLAUDE.md`, or `CONTEXT.md`
3. If found and not already loaded (either in the system prompt or previously attached for this message), the file is attached with the standard `Instructions from: <filepath>` prefix
4. Deduplication is handled per message via a claims tracking system — the same instruction file won't be attached twice within the same assistant message
5. The walk stops at the project root — files outside the worktree are not considered

This means reading a deeply nested file can dynamically inject instruction files from intermediate directories into the model's context. For example, reading `packages/foo/src/index.ts` will walk up from `packages/foo/src/` to `packages/foo/` to the project root, attaching `packages/foo/AGENTS.md` if it exists and wasn't already in the base system prompt.

**Behavioral implications:**
- Instruction files located near specific source directories are automatically activated when the model reads files in those directories
- The model may see different instruction files depending on which files it reads during a session
- This creates a form of directory-scoped instruction injection that works independently of the base system prompt discovery

(source: packages/opencode/src/session/instruction.ts:179–221; searched: rules.md, agents.md, config.md — not found in any)
