# Errata Verification Report: agents-md

## ✅ Verified Claims

1. **`OPENCODE_DISABLE_PROJECT_CONFIG` undocumented** — Verified. Not listed in cli.md:552–578 env vars table or any of rules.md, agents.md, config.md, modes.md. Source at flag.ts:89 confirms the getter exists. Source checks at config.ts:514 (skips opencode.json loading), config/paths.ts:29 (skips .opencode/ directory discovery), instruction.ts:85,126 (skips AGENTS.md/CLAUDE.md/CONTEXT.md and changes relative path resolution) all confirm the described scope.

2. **Instruction file assembly behavior** — Verified. prompt.ts:1482 contains exactly `const system = [...env, ...(skills ? [skills] : []), ...instructions]`. system.ts:48–77 confirms env info includes model name, working directory, git worktree, platform, date. instruction.ts:174 confirms each instruction gets `Instructions from: <filepath>\n<content>` format. No merging or deduplication of instruction blocks is performed.

3. **`OPENCODE_CONFIG_DIR` affects AGENTS.md and instruction resolution** — Verified. config.md:135–138 describes it only for "agents, commands, modes, and plugins just like the standard `.opencode` directory." Source at instruction.ts:25–27 confirms `globalFiles()` checks `OPENCODE_CONFIG_DIR/AGENTS.md`. instruction.ts:90–98 confirms that under `OPENCODE_DISABLE_PROJECT_CONFIG`, relative instructions resolve against `OPENCODE_CONFIG_DIR`.

4. **Glob upward walk for `instructions` array** — Verified. instruction.ts:84–88 calls `fs.globUp(instruction, ctx.directory, ctx.worktree)`. filesystem.ts:222–243 confirms `globUp()` walks upward from start to stop, matching glob patterns at each level.

5. **`CONTEXT.md` file discovery** — Verified. instruction.ts:17–21 shows `FILES = ["AGENTS.md", ...(Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT ? [] : ["CLAUDE.md"]), "CONTEXT.md" // deprecated]`. No env var can disable CONTEXT.md. Not mentioned in rules.md, agents.md, config.md, or modes.md.

6. **First-match-wins discovery vs all-matches config instructions** — Verified. instruction.ts:126–134 confirms project-level search iterates FILES types in priority; `findUp()` collects all ancestor matches for the winning type. instruction.ts:136–141 confirms global files use first-match-wins with break. instruction.ts:143–158 confirms `config.instructions` collects all glob matches via `globUp`/`glob`.

7. **Instruction sidecar attachment on file reads** — Verified. instruction.ts:186–228 confirms the `resolve()` function walks upward from a read file's directory to project root, checks for AGENTS.md/CLAUDE.md/CONTEXT.md at each ancestor, deduplicates via `claims` tracking system, and attaches with "Instructions from: <filepath>" format. Walk stops at project root (line 201). Deduplication prevents re-attaching within the same message (lines 208–216).

## ⚠️ Partially Correct Claims

1. **`OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` scope correction** — Partially correct with a factual error in the flag relationship:
   - ✅ Behavioral conclusion (setting either env var disables CLAUDE.md) is correct because `Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` is what's checked by the system (instruction.ts:19,29) and it's truthy if either `OPENCODE_DISABLE_CLAUDE_CODE` or `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` is set.
   - ❌ **Errata says**: `Flag.OPENCODE_DISABLE_CLAUDE_CODE` is defined as `OPENCODE_DISABLE_CLAUDE_CODE || truthy("OPENCODE_DISABLE_CLAUDE_CODE_PROMPT")` (lines 124–125)
   - ✅ **Source actually says** (flag.ts:47–48):
     - `OPENCODE_DISABLE_CLAUDE_CODE: OPENCODE_DISABLE_CLAUDE_CODE,` — just the const from line 21 (`truthy("OPENCODE_DISABLE_CLAUDE_CODE")`)
     - `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT: OPENCODE_DISABLE_CLAUDE_CODE || truthy("OPENCODE_DISABLE_CLAUDE_CODE_PROMPT"),`
   - The **direction of the logical OR is reversed** in the errata. The OR dependency is on `Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT`, not `Flag.OPENCODE_DISABLE_CLAUDE_CODE`.

## ✅ Verified Claims (continued)

8. **`OPENCODE_CONFIG_DIR` not documented for AGENTS.md** — Verified. The docs only mention its effect on agents/commands/modes/plugins directories. The AGENTS.md discovery effect is not documented.

## NEUTRALITY NOTES

- No suggestions for revising the errata are made
- All direct quotes from source code or docs are verified against actual files
- The minor inaccuracy on the flag dependency direction does not change the behavioral conclusion (setting either env var has the same effect)
- The errata properly cites all source references; all checked references point to correct files and approximately correct line numbers (±5 lines)
