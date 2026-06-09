# Errata Verification Report: permissions

## ✅ Verified Claims

### 1. Undocumented Permission Key: `todowrite`
- **Verified** — The `todowrite` permission key does not appear in the "Available Permissions" section of `permissions.md` (lines 123-140).
- Source `config/permission.ts:42` confirms `todowrite` is an `Action`-only schema key.
- Source `tool/todo.ts:36` confirms the tool uses `permission: "todowrite"`.
- Source `agent/agent.ts:153` confirms `general` subagent sets `todowrite: "deny"`.
- Search citation: `(searched: permissions.md - not found in any)` — correct for `permissions.md`.
- Note: `todowrite` IS documented as a tool in `docs/tools.md:212` and `docs/modes.md:232`, but the errata's claim is specifically about the permission key being absent from `permissions.md`, which is accurate.

### 2. Undocumented Permission Key: `list`
- **Verified** — The `list` permission key does not appear in the "Available Permissions" section of `permissions.md` (lines 123-140).
- Source `config/permission.ts:39` confirms `list` is a `Rule`-typed schema key.
- Source `agent/agent.ts:169` confirms the `explore` agent sets `list: "allow"`.
- Search citation: `(searched: permissions.md - not found in any)` — correct.

### 3. Undocumented Permission Keys: `plan_enter` / `plan_exit`
- **Verified** — Neither key appears in `permissions.md` (lines 123-140) or `agents.md`.
- Source `agent/agent.ts:95-96` confirms default values: `plan_enter: "deny"`, `plan_exit: "deny"`.
- Source `agent/agent.ts:117` confirms build overrides `plan_enter: "allow"`.
- Source `agent/agent.ts:132` confirms plan overrides `plan_exit: "allow"`.
- Source `run.ts:361-368` confirms both denied in non-interactive mode.
- Search citation: `(searched: permissions.md, agents.md - not found in any)` — correct.

### 4. Undocumented Behavior: `fromConfig()` Key Sorting
- **Verified** — Source `permission/index.ts:290-312` confirms the exact sorting logic:
  - Wildcard entries sorted before specific entries: `aWild === bWild ? 0 : aWild ? -1 : 1`
  - Comment explicitly states intent: "Sort top-level keys so wildcard permissions come before specific ones"
- No mention of this sort in any official doc.

### 5. Undocumented Behavior: Tool Disable Detection
- **Verified** — Source `permission/index.ts:318-329` confirms the `disabled()` function:
  - `EDIT_TOOLS = ["edit", "write", "apply_patch"]` — normalizes all three to `"edit"` for lookup
  - Only hides on `pattern === "*" && action === "deny"`
- The code matches the errata's code block exactly.
- No mention of this behavior in `permissions.md`.

### 6. Undocumented Behavior: Action-Only Permission Keys
- **Verified** — Source `config/permission.ts:42-48` confirms these Action-only keys:
  - `todowrite`, `question`, `webfetch`, `websearch`, `codesearch`, `doom_loop` — all `Schema.optional(Action)` (lines 42-48)
  - Other known keys (`read`, `edit`, `bash`, `grep`, `glob`, `list`, `task`, `lsp`, `skill`) are `Schema.optional(Rule)` (lines 34-49)
- `permissions.md:136` says `webfetch` "matches the URL" — same "matches" language used for granular keys like `grep` ("matches the regex pattern"), which implies object syntax is available when it is not.
- Search citation: `(searched: permissions.md cli.md config.md — no mention of Action-only restriction for any key)` — correct.

### 7. Undocumented Behavior: Session-Level Permission Override
- **Verified** — Source `session/prompt.ts:399` confirms `Permission.merge(input.agent.permission, input.session.permission ?? [])`.
- Source `session/llm.ts:263` confirms `const ruleset = Permission.merge(input.agent.permission ?? [], input.permission ?? [])`.
- Discovery JSON confirms: "Session permissions are merged last via Permission.merge(agent.permission, session.permission). With findLast(), session rules take highest precedence."
- `permissions.md:180` only describes agent vs global merge, omitting the session layer.

### 8. Correction: `.env` File Default Is "Ask", Not "Deny"
- **Verified** — `permissions.md:149` states: ".env files are denied by default" with code showing `"*.env": "deny"`.
- Source `agent/agent.ts:98-103` shows actual defaults:
  ```typescript
  "*.env": "ask",
  "*.env.*": "ask",
  "*.env.example": "allow",
  ```
- Action value in code is `"ask"`, not `"deny"` as documented. This is a genuine doc error.

### 9. Correction: `question` Default Is `"deny"`, Not Just "Most" Allowed
- **Verified** — `permissions.md:147` says "Most permissions default to `"allow"`."
- Source `agent/agent.ts:94` shows `question: "deny"` in defaults.
- Build and plan agents override `question` to `"allow"` (lines 116, 131), but `general` and `explore` subagents inherit the `"deny"` default.
- The docs do not qualify "most" with the specific exceptions.

### 10. Correction: Merge Order Documentation Is Incomplete
- **Verified** — `permissions.md:180` states: "Agent permissions are merged with the global config, and agent rules take precedence."
- Source analysis confirms 4 layers: defaults → user global → agent-specific → session-level.
- The session layer (highest precedence) is entirely undocumented.
- The defaults layer (lowest precedence) is not mentioned in the merge description.

### 11. Behavioral Note: Custom Wildcard Matching
- **Verified** — Source `util/wildcard.ts:1-19` confirms all described behaviors:
  - Line 7: Special regex chars escaped before `*`/`?` conversion
  - Lines 8-9: `*` → `.*`, `?` → `.`
  - Lines 12-15: Trailing ` *` → `( .*)?` making trailing args optional
  - Lines 4-5: Backslash normalization on Windows
  - Line 17: `process.platform === "win32" ? "si" : "s"` — case-insensitive on Windows
- `permissions.md:70-74` documents basic wildcards but does not mention trailing-space special case in the wildcards section (only in a tip at lines 229-230 as an example).

---

## ⚠️ Partially Correct Claims

### Claim: `--dangerously-skip-permissions` injects session-level deny rules
- **Partially correct** — The errata states in the Merge Order section: "This is particularly relevant for understanding how `opencode run --dangerously-skip-permissions` works — it injects session-level deny rules for `question`, `plan_enter`, and `plan_exit`."
- What the code shows:
  - `run.ts:354-370` defines deny rules for `question`, `plan_enter`, `plan_exit` in a `rules` variable.
  - `run.ts:389`: These rules are passed to `sdk.session.create({ title: name, permission: rules })` as session-level permissions — **regardless** of whether `--dangerously-skip-permissions` is set.
  - `run.ts:544-548`: The `--dangerously-skip-permissions` flag does NOT inject rules; it auto-replies `"once"` to asked permissions.
- **Verdict**: The session-level deny rules are injected by `opencode run` generally, not specifically by the `--dangerously-skip-permissions` flag. The flag handles already-asked permissions differently. The errata's description conflates two separate mechanisms. However, the overall point — that `opencode run` uses session-level permissions — is factually supported.

### Claim: `todowrite` not documented anywhere (search citation overscoped)
- **Minor note** — The errata searched only `permissions.md` and correctly found `todowrite` absent there. However, `todowrite` IS documented as a permission key in `docs/tools.md:212-223` and `docs/modes.md:232`. These docs mention `todowrite` in the context of tool configuration, not the permissions overview. The errata's specific claim ("not listed in Available Permissions section of permissions.md") is accurate, but the absolute framing "Undocumented Permission Key" may overstate given it appears in other doc pages.

---

## ❌ Incorrect Claims

None found. All factual claims in the errata are supported by the source code or correctly identify gaps/inaccuracies in the official documentation.

---

## ✅ Source Reference Accuracy

All source references were checked (11/11 sections, ~20 individual file:line references):

| Reference | File exists | Line approx. correct | Content supports claim |
|-----------|------------|---------------------|----------------------|
| `config/permission.ts:42` | ✓ | ✓ (line 42 = `todowrite: Schema.optional(Action)`) | ✓ |
| `config/permission.ts:39` | ✓ | ✓ (line 39 = `list: Schema.optional(Rule)`) | ✓ |
| `config/permission.ts:42-48` | ✓ | ✓ (Action-only keys at lines 42-48) | ✓ |
| `agent/agent.ts:95-96` | ✓ | ✓ (`plan_enter: "deny"`, `plan_exit: "deny"`) | ✓ |
| `agent/agent.ts:116-117,132` | ✓ | ✓ (`plan_enter: "allow"` at 117, `plan_exit: "allow"` at 132) | ✓ |
| `agent/agent.ts:153` | ✓ | ✓ (`todowrite: "deny"`) | ✓ |
| `agent/agent.ts:169` | ✓ | ✓ (`list: "allow"`) | ✓ |
| `agent/agent.ts:100-102` | ✓ | ✓ (`.env` defaults at lines 100-102) | ✓ |
| `agent/agent.ts:87-104` | ✓ | ✓ (full defaults including `question: "deny"` at line 94) | ✓ |
| `agent/agent.ts:113` | ✓ | ✓ (`Permission.merge(` for build agent) | ✓ |
| `permission/index.ts:290-312` | ✓ | ✓ (`fromConfig()` with sorting) | ✓ |
| `permission/index.ts:318-329` | ✓ | ✓ (`disabled()` function) | ✓ |
| `session/prompt.ts:399` | ✓ | ✓ (`Permission.merge(input.agent.permission, input.session.permission)`) | ✓ |
| `session/llm.ts:263` | ✓ | ✓ (`Permission.merge(input.agent.permission ?? [], input.permission ?? [])`) | ✓ |
| `cli/cmd/run.ts:361-369` | ✓ | ✓ (`plan_enter`/`plan_exit` deny rules at lines 361-368) | ✓ |
| `tool/plan-enter.txt` | ✓ | N/A (description file) | ✓ |
| `util/wildcard.ts:1-19` | ✓ | ✓ (custom matching implementation) | ✓ |

No source line was off by more than ±2 lines.

---

## ⚠️ Potential Inferences

### The errata infers `todowrite` is Action-only from the schema type
- The schema `config/permission.ts:42` declares `todowrite: Schema.optional(Action)`, confirming it's Action-only. This is a direct inference from the schema, not speculation. Verified as correct.

### The errata claims `question` denied affects subagents that don't override it
- Source `agent/agent.ts:147-186` confirms `general` and `explore` subagents merge defaults (which include `question: "deny"`) without overriding `question`. The `Permission.merge()` at lines 150-151 and 163-164 for `general` and `explore` respectively only override specific keys — neither touches `question`. This inference is correct.

---

## Summary

| Category | Count |
|----------|-------|
| ✅ Verified claims | 11 |
| ⚠️ Partially correct claims | 2 (minor framing issues) |
| ❌ Incorrect claims | 0 |
| All source references accurate | ✓ |
