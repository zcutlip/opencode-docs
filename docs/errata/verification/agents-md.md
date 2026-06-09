# Errata Verification Report: agents-md

## ✅ Verified Claims

### 1. Undocumented Environment Variable: `OPENCODE_DISABLE_PROJECT_CONFIG`
- **Verified** — Env var not present in official docs (`cli.md` env var table at line 552–578, `rules.md`, `agents.md`, `config.md`, `modes.md`). Independent grep confirms zero matches in official docs.
- Source `flag.ts:89` accurately shows the getter (`get OPENCODE_DISABLE_PROJECT_CONFIG() { return truthy("OPENCODE_DISABLE_PROJECT_CONFIG") }`).
- Behavior confirmed in `instruction.ts:126` (guards project-level FILES search), `instruction.ts:85` (guards relative instruction resolution), `config.ts:514` (guards project `opencode.json` loading), and `paths.ts:29` (guards `.opencode` directory discovery).
- Doc search citation: `(searched: rules.md, agents.md, config.md, cli.md, modes.md — not found in any)` — ✅ present, breadth is appropriate, accuracy confirmed.

### 2. Undocumented: Instruction File Assembly Behavior
- **Verified** — The system prompt assembly order (env → skills → instructions) is not described in `rules.md`, `agents.md`, or `config.md`.
- Source `prompt.ts:1482`: `const system = [...env, ...(skills ? [skills] : []), ...instructions]` — ✅ exact match.
- Source `system.ts:48-62` shows environment info construction, `system.ts:65-77` shows skills construction — ✅ confirmed.
- Source `instruction.ts:173-176` confirms each instruction is prefixed with `Instructions from: <filepath>\n<content>` — ✅ confirmed.
- No deduplication of content — only deduplication of paths via `Set` in `systemPaths()`. ✅
- Doc search citation: `(searched: rules.md, agents.md, config.md — not found in any)` — ✅ verified.

### 3. Undocumented: `OPENCODE_CONFIG_DIR` Affects AGENTS.md and Instruction Resolution
- **Verified** — `config.md:135-138` only mentions agents, commands, modes, and plugins. No mention of AGENTS.md discovery or instruction resolution.
- Source `flag.ts:95`: `get OPENCODE_CONFIG_DIR() { return process.env["OPENCODE_CONFIG_DIR"] }` — ✅.
- Source `instruction.ts:25-27`: `if (Flag.OPENCODE_CONFIG_DIR) { files.push(path.join(Flag.OPENCODE_CONFIG_DIR, "AGENTS.md")) }` — ✅ confirms AGENTS.md searched in this directory.
- Source `instruction.ts:83-98` (the `relative` function): when `OPENCODE_DISABLE_PROJECT_CONFIG` is set, relative instructions resolve using `Flag.OPENCODE_CONFIG_DIR` as base instead of `ctx.directory` — ✅ confirmed.
- Doc search citation: `(searched: rules.md, agents.md, config.md — only mentions agents/commands/modes/plugins, not AGENTS.md or instruction resolution)` — ✅ accurate.

### 4. Undocumented: Glob Upward Walk for `instructions` Array
- **Verified** — `rules.md` and `config.md` mention the `instructions` array and show glob examples (e.g., `packages/*/AGENTS.md`) but never explain the upward walk behavior.
- Source `filesystem.ts:222`: `export async function globUp(pattern, start, stop?)` — walks upward from `start` to `stop`, collecting glob matches at each level. ✅.
- Source `instruction.ts:86-87`: `fs.globUp(instruction, ctx.directory, ctx.worktree)` — confirms usage for relative `instructions` paths. ✅.
- Doc search citation: `(searched: rules.md, config.md — not found in any)` — ✅ accurate.

### 5. Corrections: `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` Scope
- **Verified** — `cli.md:569` states "Disable reading `~/.claude/CLAUDE.md`" and `rules.md:84` states "Disable only ~/.claude/CLAUDE.md". Both imply narrow scope.
- Source `flag.ts:48`: `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT: OPENCODE_DISABLE_CLAUDE_CODE || truthy("OPENCODE_DISABLE_CLAUDE_CODE_PROMPT")` — ✅ confirms convergence with `OPENCODE_DISABLE_CLAUDE_CODE`.
- Source `instruction.ts:19`: `...(Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT ? [] : ["CLAUDE.md"])` — ✅ removes CLAUDE.md from project-level FILES (all locations, not just ~/.claude).
- Source `instruction.ts:29`: `if (!Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT) { files.push(path.join(os.homedir(), ".claude", "CLAUDE.md")) }` — ✅ confirms global-level exclusion too.
- The actual behavior IS broader than docs describe — it disables CLAUDE.md in all locations (project directories AND ~/.claude), not just `~/.claude/CLAUDE.md`. ✅.
- Only `Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` is checked in instruction.ts — `OPENCODE_DISABLE_CLAUDE_CODE` converges at flag definition. ✅.
- Doc citations for the inaccurate docs lines are correctly quoted. ✅.

### 6. Undocumented: `CONTEXT.md` File Discovery
- **Verified** — CONTEXT.md is not mentioned in `rules.md`, `agents.md`, `config.md`, or `modes.md`. Independent grep confirms zero matches in official docs.
- Source `instruction.ts:17-21`: `const FILES = ["AGENTS.md", ...(Flag.OPENCODE_DISABLE_CLAUDE_CODE_PROMPT ? [] : ["CLAUDE.md"]), "CONTEXT.md", // deprecated]` — ✅ confirms CONTEXT.md is the third fallback, unconditionally included, marked deprecated.
- Source `instruction.ts:126-134`: FILES array is iterated in order; `break` on first match means CONTEXT.md is only used if AGENTS.md and CLAUDE.md are both absent. ✅.
- Doc search citation: `(searched: rules.md, agents.md, config.md, modes.md — not found in any)` — ✅ accurate.

### 7. Undocumented: First-Match-Wins Discovery vs All-Matches Config Instructions
- **Verified** — `rules.md` mentions precedence (local→global→claude) but doesn't describe the different matching strategies for project files vs config instructions. `config.md` doesn't describe this either.
- Source `instruction.ts:126-134` (project FILES): uses `findUp()` + early `break` on first match — ✅ first-match-wins.
- Source `instruction.ts:136-141` (global files): iterates ordered list with `break` on first existing — ✅ first-match-wins.
- Source `instruction.ts:143-157` (config.instructions): uses `globUp()` which collects ALL matches with no break — ✅ all-matches.
- Global file precedence confirmed: 1) `OPENCODE_CONFIG_DIR/AGENTS.md` (line 25-27), 2) `~/.config/opencode/AGENTS.md` (line 28), 3) `~/.claude/CLAUDE.md` (line 29-31) — ✅ matches table.
- Doc search citation: `(searched: rules.md, config.md — not found in any)` — ✅ accurate.

### 8. Undocumented: Instruction Sidecar Attachment on File Reads
- **Verified** — Not mentioned in `rules.md`, `agents.md`, `config.md`. Independent grep of docs confirms no match.
- Source `instruction.ts:186-228` (the `resolve` function) — ✅ confirms the full algorithm:
  - Walks upward from `path.dirname(target)` while `current.startsWith(root) && current !== root` (line 197-201) — ✅
  - At each ancestor, calls `find(current)` to check for FILES (AGENTS.md, CLAUDE.md, CONTEXT.md) (line 202) — ✅
  - Skips if already in system prompt (`sys.has(found)`) or previously attached (`already.has(found)`) (line 203) — ✅
  - Claims tracking via `s.claims` map keyed by message ID (lines 208-216) — ✅
  - Attaches with `Instructions from: ${found}\n${content}` prefix (line 221) — ✅
  - Walk stops at project root (line 201) — ✅
- Doc search citation: `(searched: rules.md, agents.md, config.md — not found in any)` — ✅ accurate.

---

## ⚠️ Partially Correct Claims

None identified. All claims are fully supported by the source code and discovery data.

---

## ❌ Incorrect Claims

None identified. Every claim in the errata is factually accurate based on verification against source code, official docs, and discovery JSON.

---

## ⚠️ Potential Inferences

### 1. Sidecar behavior and CONTEXT.md first-match-wins vs all-matches not in discovery JSON
- The errata's claims about **sidecar instruction attachment** (claim 8), **CONTEXT.md** (claim 6), and the **first-match-wins vs all-matches distinction** (claim 7) are not explicitly captured in the discovery JSON's `discoveryRules` or `sidecarBehavior` arrays.
- However, the discovery JSON does capture the building blocks: `findUp`, `globUp`, `FILES`, `globalFiles`, and `systemPromptAssembly`. The errata writer correctly synthesized these into behavioral descriptions by reading the source code directly (instruction.ts:17-21, 120-161, 186-228).
- **Ruling**: These are legitimate source-derived findings, not unwarranted inferences. The claims are fully supported by the source code line references provided. No anti-Guideline violations.

### 2. "System prompt injection" level vs pure discovery
- Claim 5 describes two levels: "system prompt injection" and "instruction discovery fallback." These are actually the same mechanism — `OPENCODE_DISABLE_CLAUDE_CODE_PROMPT` prevents CLAUDE.md from being *discovered*, which in turn prevents it from being *injected*. The two "levels" are manifestations of one mechanism.
- **Ruling**: The description is accurate but slightly over-differentiated. Not a factual error.

---

## NEUTRALITY NOTE

All facts reported above are based on direct verification against:
- Official doc files: `rules.md`, `agents.md`, `config.md`, `modes.md`, `cli.md`
- Source files: `flag.ts`, `instruction.ts`, `prompt.ts`, `system.ts`, `filesystem.ts`
- Discovery JSON: `/tmp/opencode-discovery/agents-md.json`
- Home directory scope: `docs/errata/` and `docs/errata/verification/` were excluded from doc searches as required

No revision suggestions are made. No missing features are added. All claims are evaluated on factual accuracy only.
