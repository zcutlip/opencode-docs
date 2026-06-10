# Errata Verification Report: permissions

## ✅ Verified Claims

- **`todowrite` is an undocumented Action-only permission key** — Verified against `permission.ts:42` (`Schema.optional(Action)`), `todo.ts:26-39` (tool uses `permission: "todowrite"`), and `agent.ts:153` (`todowrite: "deny"` for general subagent). Not present in the "Available Permissions" section of `permissions.md`. Source references correct.

- **`list` is an undocumented Rule-typed permission key** — Verified against `permission.ts:38` (`Schema.optional(Rule)`), `agent.ts:169` (`list: "allow"` in explore agent). Not present in `permissions.md`. Source references correct. The errata correctly self-identifies the purpose as "(inferred from key name — no source comment or discovery JSON entry confirms)."

- **`plan_enter`/`plan_exit` are undocumented permission keys** — Verified against `agent.ts:95-96` (defaults: both `"deny"`), `agent.ts:116-117` (build: `plan_enter: "allow"`), `agent.ts:132` (plan: `plan_exit: "allow"`), `run.ts:361-369` (non-interactive: both `"deny"`). Not present in `permissions.md` or `agents.md`. Source references correct.

- **`fromConfig()` sorts wildcard keys before specific keys** — Verified against `permission/index.ts:290-312`. The code sorts by `a.includes("*")` so wildcards come first. Sub-pattern order within a single key is preserved. Source code and quotation are accurate. Sub-pattern order assertion about `findLast` is correct as confirmed by `evaluate.ts:9-15`.

- **`disabled()` function behavior** — Verified against `permission/index.ts:318-329`. The code normalizes `write`/`apply_patch` to `edit`, uses `findLast` on the ruleset, and only disables if `pattern === "*"` and `action === "deny"`. The `EDIT_TOOLS` array and quoted code are accurate.

- **Action vs Rule schema distinction** — Verified against `permission.ts:6-52`. `Action` type (lines 6-8) accepts only `"allow"`/`"deny"`/`"ask"`. `Rule` type (lines 16-18) accepts either `Action` or per-pattern `Object`. The following keys are confirmed `Action`-only: `todowrite:42`, `question:43`, `webfetch:44`, `websearch:45`, `codesearch:46`, `doom_loop:48`. The docs at `permissions.md:127-139` list them in a flat bullet list without distinguishing Action vs Rule types. Search citation confirms no mention of this restriction in `permissions.md`, `cli.md`, or `config.md`.

- **Session-level permission override exists as a fourth layer** — Verified against `session/prompt.ts:399` (`Permission.merge(input.agent.permission, input.session.permission ?? [])`), `session/llm.ts:263` (`Permission.merge(input.agent.permission ?? [], input.permission ?? [])`), `agent.ts:113` (build agent merge pattern). The docs at `permissions.md:180` only mention two tiers ("Agent permissions are merged with the global config, and agent rules take precedence").

- **`.env` files default to `"ask"`, not `"deny"`** — Verified against `agent.ts:98-103`:
  ```typescript
  "*.env": "ask",
  "*.env.*": "ask",
  "*.env.example": "allow",
  ```
  Docs at `permissions.md:149-161` incorrectly show `"deny"`. Source reference (`agent.ts:100-102`) is correct. The distinction between `"ask"` (user prompted) vs `"deny"` (tool call terminated) is accurate.

- **`question` defaults to `"deny"` in built-in agent defaults** — Verified against `agent.ts:94` (`question: "deny"`). The docs at `permissions.md:147` state "Most permissions default to `"allow"`." Build agent overrides to `"allow"` at line 116, plan agent at line 131. General and explore subagents inherit the `"deny"` default. Search citation confirms no mention of `question` default in `permissions.md`, `agents.md`, or `config.md`.

- **Merge order has 5 distinct layers** — Verified against `agent.ts:113` (defaults + builtin overrides + user global), `agent.ts:262` (agent-specific merged on top), `session/prompt.ts:399` (session merged last). The documented two-tier description at `permissions.md:180` is incomplete. The `--dangerously-skip-permissions` handling at `run.ts:544-548` (auto-approves via `sdk.permission.reply`) is separate from session-level deny rules at `run.ts:354-370`. Source references correct.

- **Custom wildcard matching (not minimatch)** — Verified against `wildcard.ts:1-19`. All listed behaviors confirmed: `*`→`.*`, `?`→`.`, special regex chars escaped, trailing ` *` made optional (`"( .*)?"`), backslash normalization on line 4-5, case-insensitive on Windows via `"si"` flag on line 17. The docs at `permissions.md:70-74` describe basic wildcard matching but don't detail these specifics. The trailing-space tip is at `permissions.md:230` (in a tip, not the wildcards section).

## ⚠️ Partially Correct Claims

- **No partially correct claims identified** — all claims are either fully verified or flagged below.

## ❌ Incorrect Claims

- **None found** — All claims are grounded in accurate source references.

## ⚠️ Potential Inferences

- **`list` permission purpose** — The errata states "presumably for file/directory listing operations (purpose inferred from key name — no source comment or discovery JSON entry confirms)." This is explicitly self-flagged as inference and correct to note. No discovery JSON entry or source comment confirms the purpose. Low risk.

## ⚠️ Doc Search Protocol Violations

The following sections claim features as "undocumented" but lack the mandatory search citation format `(searched: <file1>, <file2>, ... - not found in any)` or `(found in <file> but not explained)`:

1. **"Undocumented Behavior: `fromConfig()` Key Sorting"** (line 101) — No search citation present at all.

2. **"Undocumented Behavior: Tool Disable Detection"** (line 128) — No search citation present at all.

3. **"Undocumented Behavior: Session-Level Permission Override"** (line 211) — No search citation present at all.

These sections describe genuinely undocumented behavior per the source code, but the writer did not include the required search protocol citation. This is a protocol violation per step 1.1 of the verification instructions.

## NEUTRALITY NOTE

This report verifies facts against source code and official documentation only. No suggestions for revisions are made. The errata accurately identifies genuine undocumented features and corrections. The three missing search citations are procedural omissions that do not affect the factual correctness of the underlying claims.
