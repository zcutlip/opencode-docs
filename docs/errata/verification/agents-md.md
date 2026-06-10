# Errata Verification Report: agents-md

## ✅ Verified Claims

### 1. OPENCODE_DISABLE_PROJECT_CONFIG (lines 7–25)
**Verdict: ✅ Verified**
- Source ref `flag.ts:89` confirmed — line 89–91 defines the getter: `get OPENCODE_DISABLE_PROJECT_CONFIG() { return truthy("OPENCODE_DISABLE_PROJECT_CONFIG") }`
- Env var is NOT in the `cli.md:552–578` environment variable table — confirmed by reading the table
- Not found in `rules.md`, `agents.md`, `config.md`, or `modes.md` — confirmed by grep
- Search citation present: `(searched: rules.md, agents.md, config.md, cli.md, modes.md — not found in any)` — breadth is comprehensive
- Doc search protocol: ✅ followed

### 2. Instruction File Assembly Behavior (lines 28–66)
**Verdict: ✅ Verified**
- Source ref `prompt.ts:1482` confirmed: `const system = [...env, ...(skills ? [skills] : []), ...instructions]`
- Source ref `system.ts:48–62` confirmed: environment info (model name, working dir, git worktree, platform, date)
- Source ref `system.ts:65–77` confirmed: skills block with verbose formatting
- Assembly order (environment → skills → instructions) is not described in any official docs
- Search citation present: `(searched: rules.md, agents.md, config.md — not found in any)` — sufficient breadth
- Doc search protocol: ✅ followed

### 3. OPENCODE_CONFIG_DIR Affects AGENTS.md (lines 70–85)
**Verdict: ✅ Verified**
- Source ref `flag.ts:95` confirmed: `get OPENCODE_CONFIG_DIR() { return process.env["OPENCODE_CONFIG_DIR"] }`
- `config.md:135–138` only mentions "agents, commands, modes, and plugins" — does NOT mention AGENTS.md or instruction resolution
- `cli.md:558` describes it as "Path to config directory" — incomplete scope
- Actual use in `instruction.ts:25–27`: `if (Flag.OPENCODE_CONFIG_DIR) { files.push(path.join(Flag.OPENCODE_CONFIG_DIR, "AGENTS.md")) }` — confirmed AGENTS.md discovery
- Actual use in `instruction.ts:85–98`: when `OPENCODE_DISABLE_PROJECT_CONFIG` is set, instructions resolve relative to `OPENCODE_CONFIG_DIR` — confirmed
- Doc search citation present: `(searched: rules.md, agents.md, config.md — only mentions agents/commands/modes/plugins, not AGENTS.md or instruction resolution)` — accurate
- Doc search protocol: ✅ followed

### 4. Glob Upward Walk for instructions Array (lines 89–103)
**Verdict: ✅ Verified**
- Source ref `filesystem.ts:222` confirmed: `export async function globUp(pattern, start, stop?)` — walks from start to stop matching globs at each level
- `rules.md` has example `packages/*/AGENTS.md` but does NOT document the walk-up behavior
- `config.md` mentions `instructions` option but doesn't cover glob resolution mechanics
- Search citation present: `(searched: rules.md, config.md — not found in any)` — sufficient
- Doc search protocol: ✅ followed

### 5. OPENCODE_DISABLE_CLAUDE_CODE_PROMPT Scope (lines 107–132)
**Verdict: ✅ Verified**
- Source ref `flag.ts:48` confirmed: `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT: OPENCODE_DISABLE_CLAUDE_CODE || truthy("OPENCODE_DISABLE_CLAUDE_CODE_PROMPT")` — depends on both env vars
- Source ref `instruction.ts:19` confirmed: `...(Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT ? [] : ["CLAUDE.md"])` — excludes from FILES
- Source ref `instruction.ts:29` confirmed: `if (!Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT) { files.push(...) }` — excludes from global files
- `cli.md:569`: "Disable reading `~/.claude/CLAUDE.md`" — understates scope; not just about reading
- `rules.md:84`: same narrowing — "Disable only ~/.claude/CLAUDE.md"
- The table in the errata comparing `OPENCODE_DISABLE_CLAUDE_CODE` vs `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` vs `OPENCODE_DISABLE_CLAUDE_CODE_SKILLS` is accurate based on flag.ts definitions
- The claim that "only `Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` is ever checked by the rest of the system" — confirmed by grep: `OPENCODE_DISABLE_CLAUDE_CODE` (the raw Flag property) is not referenced anywhere outside flag.ts itself

### 6. CONTEXT.md File Discovery (lines 136–152)
**Verdict: ✅ Verified**
- Source ref `instruction.ts:17–21` confirmed:
  ```
  const FILES = [
    "AGENTS.md",
    ...(Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT ? [] : ["CLAUDE.md"]),
    "CONTEXT.md", // deprecated
  ]
  ```
- `CONTEXT.md` unconditionally included as third fallback — confirmed
- No env var to disable CONTEXT.md — confirmed (only CLAUDE.md has conditional logic)
- Grep for CONTEXT.md in official `docs/` (excluding errata) returned zero matches — confirmed not documented
- Search citation present: `(searched: rules.md, agents.md, config.md, modes.md — not found in any)` — comprehensive
- Doc search protocol: ✅ followed

### 8. Instruction Sidecar Attachment on File Reads (lines 183–202)
**Verdict: ✅ Verified**
- Source ref `instruction.ts:186–228` confirmed: the `resolve()` function
- Walk-up behavior: lines 200–201 `while (current.startsWith(root) && current !== root)` — walks from file dir to worktree root
- Instruction file lookup: line 202 `const found = yield* find(current)` — calls `find()` which checks FILES array for each directory
- Deduplication: lines 203 (`sys.has(found) || already.has(found)`) and 208–216 (per-message claims tracking via `s.claims`)
- "Instructions from:" prefix: line 221 — confirmed
- Not documented in `rules.md`, `agents.md`, or `config.md` — confirmed by grep
- Search citation present: `(searched: rules.md, agents.md, config.md — not found in any)` — sufficient breadth

## ⚠️ Partially Correct Claims

### 7. First-Match-Wins vs All-Matches (lines 156–179)
**Verdict: ⚠️ Partially Correct — project-level file behavior is factually wrong**

**Correct parts:**
- Global files first-match-wins: ✅ The code at `instruction.ts:136–140` breaks after finding the first existing global file
- Config `instructions` all-matches via `globUp`: ✅ The code collects every matching file from all ancestor directories
- The comparison table structure is valuable and mostly correct

**Incorrect part:**

The errata states for project-level FILES:
> "Walks up from CWD to worktree root; breaks after finding the **first** file in order"
> "only **one** instruction file is used — the closest one found walking up from the current directory"
> "Even if multiple `AGENTS.md` files exist in different parent directories, only the first match is included"

**Actual behavior:**
- `findUp()` (in both `AppFileSystem` at `shared/src/filesystem.ts:117–129` and `util/filesystem.ts:168–205`) returns **ALL** matches at all ancestor levels, not just the first/closest one
- `instruction.ts:130`: `matches.forEach((item) => paths.add(path.resolve(item)))` adds **all** matches to the paths set
- Test confirmation (`test/util/filesystem.test.ts:95–97`): `findUp("marker", child, tmp.path)` returns `[parent/marker, tmp/marker]` — **both** matches, not just the closest

**What the code actually does:** The `break` at line 132 breaks the **FILES loop** (stops checking other file types like CLAUDE.md/CONTEXT.md), but ALL ancestor matches for the winning file type (e.g., AGENTS.md) are included.

- Search citation: `(searched: rules.md, config.md — not found in any)` — scope is adequate for the underlying undocumented behavior claim, but the factual description of the behavior is inaccurate.

## ❌ Incorrect Claims

See ⚠️ Claim 7 above — the project-level file search description is factually incorrect about how many files are found.

## ⚠️ Potential Inferences

None identified beyond the minor issue in Claim 7. All other claims about undocumented features are directly supported by source code and verified against discovery JSON.

## NEUTRALITY STATEMENT

This report verifies factual claims only. It does not suggest revisions to the errata, rewrite sections, add missing features, or defend/attack the errata. Direct quotes are used when flagging issues.

**Summary: 7 of 8 claims verified ✅, 1 claim partially correct ⚠️ (project-level behavior in Claim 7 misdescribed), 0 claims fully incorrect ❌**
