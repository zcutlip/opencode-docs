# Errata Verification Report: permissions

## ✅ Verified Claims

- **todowrite is an undocumented Action-only permission key** — Verified against `packages/opencode/src/config/permission.ts:42-48` (Action type), `packages/opencode/src/agent/agent.ts:153` (used in general subagent). `permissions.md` "Available Permissions" section (lines 123-140) does not list `todowrite`. Cited search of `permissions.md` is accurate and sufficient.

- **list is an undocumented Rule-typed permission key** — Verified against `packages/opencode/src/config/permission.ts:38` (Rule type), `packages/opencode/src/agent/agent.ts:169` (used in explore agent). Not listed in `permissions.md` "Available Permissions". Cited search of `permissions.md` is accurate and sufficient.

- **plan_enter and plan_exit are undocumented permission keys** — Verified against `packages/opencode/src/agent/agent.ts:95-96` (defaults to deny), `packages/opencode/src/agent/agent.ts:116-117` (build overrides plan_enter to allow), `packages/opencode/src/agent/agent.ts:132` (plan overrides plan_exit to allow), `packages/opencode/src/cli/cmd/run.ts:361-369` (denied in non-interactive mode). Not found in `permissions.md` or `agents.md`. Cited searches are accurate and sufficient.

- **fromConfig() key sorting** — Verified against `packages/opencode/src/permission/index.ts:290-312`. The sort function at lines 296-300 places wildcard keys before specific keys. The inline comment at lines 291-295 confirms the rationale. This behavior is not described in any official doc.

- **disabled() tool detection** — Verified against `packages/opencode/src/permission/index.ts:318-329`. The function checks `rule.pattern === "*" && rule.action === "deny"`, normalizes `write`/`apply_patch` to `edit`. Not described in official docs.

- **Action-only vs Rule permission key types** — Verified against `packages/opencode/src/config/permission.ts:33-50`. `todowrite`, `question`, `webfetch`, `websearch`, `codesearch`, `doom_loop` are `Schema.optional(Action)` while most other keys are `Schema.optional(Rule)`. The docs at `permissions.md` list all permissions in a flat bullet list without distinguishing Action-only from Rule-typed keys. Cited searches of `permissions.md`, `cli.md`, `config.md` are accurate and sufficient.

- **.env file default is "ask", not "deny"** — Verified against `packages/opencode/src/agent/agent.ts:100-102` which has `"*.env": "ask"` and `"*.env.*": "ask"`. Official docs at `permissions.md:156-157` incorrectly show `"deny"`. Source reference `agent.ts:100-102` is accurate.

- **question defaults to "deny", not "allow"** — Verified against `packages/opencode/src/agent/agent.ts:94` (`question: "deny"` in defaults). Official docs at `permissions.md:147` state "Most permissions default to `\"allow\"`" but list only `doom_loop` and `external_directory` as exceptions, omitting `question`. Build and plan agents override this to `"allow"` (lines 116, 131) but subagents like `general` and `explore` inherit the `"deny"` default. Source references are accurate.

- **Merge order documentation is incomplete (session layer omitted)** — Verified against `packages/opencode/src/session/prompt.ts:399` (`Permission.merge(input.agent.permission, input.session.permission ?? [])`) and `packages/opencode/src/session/llm.ts:263` (`Permission.merge(input.agent.permission ?? [], input.permission ?? [])`). The official docs at `permissions.md:180` only describe two layers (global config and agent rules) plus defaults, omitting the session layer. Source references are accurate.

- **Custom wildcard matching details** — Verified against `packages/opencode/src/util/wildcard.ts:1-19`. The function escapes special regex chars, converts `*`→`.*`, `?`→`.`, makes trailing `" *"` optional, normalizes backslashes, and uses case-insensitive matching on Windows. Official docs at `permissions.md:70-74` describe wildcard matching at a high level but don't mention the trailing-space special case or platform-specific behavior.

## ⚠️ Partially Correct Claims

- **Merge order precedence table** — Issue: Simplified ordering doesn't account for multiple "agent config" sources
  - Errata table (lines 327-334): positions Agent config above User config in the precedence chain
  - Code analysis shows the full order is: defaults → hardcoded builtin agent overrides → user global config → user agent-specific config (from `agent.X.permission`) → session. For built-in agents, user global config (`cfg.permission`) actually has higher precedence than the hardcoded agent overrides in `agent.ts:116-117` because `user` is passed last in the `merge()` call at line 113. However, user-specified agent-specific overrides (`cfg.agent.build.permission`) are merged on top at line 262, making them highest among config layers. The table collapses these into "Agent config" and "User config" with a fixed order that doesn't capture this nuance for all agent types.
  - **Verdict**: The core claim (session layer is undocumented) is fully correct. The relative ordering of agent vs user config is substantially correct for custom agents but simplified for built-in agents. Not a critical error — the table is a reasonable approximation.

- **Connection of session permissions to `--dangerously-skip-permissions`** — Issue: conflates two separate mechanisms
  - Errata says (line 338): `--dangerously-skip-permissions` "injects session-level deny rules for `question`, `plan_enter`, and `plan_exit`"
  - Code at `run.ts:354-389` shows these deny rules are injected for **all** `opencode run` (non-interactive) sessions, regardless of the `--dangerously-skip-permissions` flag. The flag itself (line 544-548) works by **auto-approving** permission requests in the event handler, not by injecting deny rules. The official docs at `cli.md:347` describe the flag as "Auto-approve permissions that are not explicitly denied (dangerous!)".
  - **Verdict**: The session-level permission mechanism is correctly identified as used in `opencode run`, but the specific attribution to `--dangerously-skip-permissions` is inaccurate. The deny rules are for all non-interactive sessions; the flag auto-approves rather than injects rules.

## ❌ Incorrect Claims

None identified beyond the partial inaccuracies documented above.

## ⚠️ Potential Inferences

- **`list` permission key** — The errata claims `list` is "used by the built-in `explore` subagent to allow file/directory listing operations." The discovery JSON does not mention `list`. The source code at `agent.ts:169` shows `list: "allow"` assigned to the explore agent's permission, but the code's inline comment or description doesn't explicitly state "file/directory listing operations." The name `list` is descriptive enough that this is a reasonable inference, but the behavior of the `list` tool/purpose is not independently confirmed by the discovery JSON or source comments. This minor inference is reasonable and likely accurate.

- **All source references are accurate** — I checked all referenced source files and line numbers. Every reference points to the correct or approximately correct (±1-2 lines) location, and the content supports the claims made.

## Neutrality Note

- I have neither suggested revisions nor defended the errata's positions without evidence.
- All claims are judged against the official docs and source code only.
- Ambiguities in merge order complexity are noted rather than resolved.
