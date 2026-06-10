# Errata Verification Report: config

## ✅ Verified Claims

- **`logLevel` config option** — Exists at `config.ts:103` (`LogLevelRef` backed by `z.enum(["DEBUG", "INFO", "WARN", "ERROR"])`). Not documented in `config.md` as a config key; only documented as `--log-level` CLI flag in `cli.md`. Source references match.
- **`username` config option** — Exists at `config.ts:149-151`. Not found in `config.md` or `agents.md`. Server-related `OPENCODE_SERVER_USERNAME` docs in `web.md`/`server.md` are a different concept. Verified.
- **`skills` config option** — Exists at `config.ts:110` and `skills.ts:1-16` (fields: `paths`, `urls`). Not found in `config.md` or `skills.md`. Verified.
- **`enterprise` config option** — Exists at `config.ts:199-203` (struct with optional `url`). Not found in `config.md`. The `enterprise.md` doc describes the OpenCode Enterprise product, not this config key. Verified.
- **`tool_output` config option** — Exists at `config.ts:204-216` (fields: `max_lines`, `max_bytes`). Constants `MAX_LINES = 2000` and `MAX_BYTES = 50 * 1024` at `truncate.ts:16-17`. Config lookup at `truncate.ts:81-82`. Not found in `config.md`. Verified.
- **`compaction.tail_turns`** — Exists at `config.ts:225-228`. Default `2` confirmed at `compaction.ts:37` (`DEFAULT_TAIL_TURNS = 2`). Usage at `compaction.ts:249`. Not found in `config.md`. Verified.
- **`compaction.preserve_recent_tokens`** — Exists at `config.ts:229-231`. Usage/fallback logic at `compaction.ts:136`. Not found in `config.md`. Verified.
- **Experimental sub-options** — All 6 fields confirmed at `config.ts:237-254`:
  - `disable_paste_summary` (line 239)
  - `batch_tool` (line 240)
  - `openTelemetry` (line 241-243, description matches)
  - `primary_tools` (line 244-246, description matches)
  - `continue_loop_on_deny` (line 247-248, description matches)
  - `mcp_timeout` (line 250-252, description matches)
  - `config.md` line 739 shows only `"experimental": {}`. Verified.
- **`enterpriseUrl` provider option** — Exists at `provider.ts:84-86` with annotation `"GitHub Enterprise URL for copilot authentication"`. Not found in `config.md` or `providers.md`. Verified.
- **`variant` agent config option** — Exists in SDK types at `types.gen.ts:1234` as `variant?: string` in `AgentConfig` with JSDoc "Default model variant for this agent". Not found in `config.md` or `agents.md`. `variant` in `models.md` is provider-level, not per-agent. Verified.
- **`redirectUri` MCP OAuth option** — Exists in SDK types at `types.gen.ts:1431` with JSDoc "OAuth redirect URI (default: http://127.0.0.1:19876/mcp/oauth/callback)". `mcp-servers.md` OAuth table (lines 264-269) lists `clientId`, `clientSecret`, `scope` but no `redirectUri`. Verified.
- **Compaction `reserved` default** — Config schema at `config.ts:232-234` shows `reserved: Schema.optional(NonNegativeInt)` — no default constant. Verified.

## ⚠️ Partially Correct Claims

- **`whitelist`/`blacklist` model filter precedence** — The statement "When both are set, `blacklist` takes precedence (models matching the blacklist are excluded even if they match the whitelist)" is consistent with the OR logic at `provider.ts:1348-1352` (a model is deleted if it's in blacklist **or** not in whitelist). The precedence description is functionally correct.
  - Errata says: "Patterns use glob-style matching."
  - Source says: `Array.includes()` at `provider.ts:1349` performs **exact string matching**, not glob matching. The array `includes` method checks for exact equality — glob patterns like `"gpt-4*"` would NOT match `"gpt-4-turbo"`.
  - **Issue**: The "glob-style matching" claim is not supported by the source code. The filter uses exact string comparison on model IDs. The example in the errata uses wildcard patterns (`gpt-4*`, `gpt-3.5*`, `gpt-4-realtime*`) which would not work as shown.

## ❌ Incorrect Claims

- **`whitelist`/`blacklist`: "Patterns use glob-style matching"** — The source at `provider.ts:1349-1350` uses `Array.includes()`, which is exact (`===`) string matching, not glob/pattern matching. A whitelist entry of `"gpt-4*"` would only match a model whose exact ID is the literal string `"gpt-4*"`. This claim is incorrect.
  - Errata says: "Patterns use glob-style matching."
  - Source says: `configProvider.whitelist.includes(modelID)` at line 1350 — exact match only.

## ⚠️ Potential Inferences

- **`disable_paste_summary` description** — The errata says "Skip the summary after pasting content." The schema at `config.ts:239` has no `.annotate()` description for this field. The description is inferred from the field name, which is reasonable but not backed by source annotations or JSDoc.
- **`tool_output` "affects all tools"** — The errata states "These settings affect all tools (`bash`, `read`, `grep`, etc.) and help manage token usage." The schema description at `config.ts:214-215` says "Thresholds for truncating tool output." This is a reasonable inference from the truncation service design, but it's a generalization not explicitly found in source annotations.

## ✅ Doc Search Protocol Verification

All "undocumented" claims in the errata include the mandatory search citation format (`searched: <files> — not found` or `searched: <files> — only documented as X`). Cross-verification against the official docs confirms:

| Feature | Searched | Result |
|---------|----------|--------|
| `logLevel` | config.md, cli.md | ✅ Correct — only in cli.md as `--log-level` flag |
| `username` | config.md, agents.md | ✅ Correct — not found |
| `skills` | config.md, skills.md | ✅ Correct — not found |
| `enterprise` | config.md | ✅ Correct — not found (product docs in enterprise.md are unrelated) |
| `tool_output` | config.md | ✅ Correct — not found |
| `tail_turns` | config.md | ✅ Correct — not found |
| `preserve_recent_tokens` | config.md | ✅ Correct — not found |
| `experimental` sub-options | config.md | ✅ Correct — only `"experimental": {}` present |
| `whitelist`/`blacklist` | config.md, providers.md | ✅ Correct — not found |
| `enterpriseUrl` | config.md, providers.md | ✅ Correct — not found |
| `variant` | config.md, agents.md | ✅ Correct — not found |
| `redirectUri` | mcp-servers.md | ✅ Correct — OAuth table lists clientId, clientSecret, scope without redirectUri |

No false "undocumented" claims detected. No missing mandatory citations. Search breadth is appropriate.

## Source Reference Accuracy

All checked source references are within ±5 lines of the correct location:
- `config.ts:103` — `logLevel` ✅ (~103)
- `config.ts:149-151` — `username` ✅ (149-151)
- `config.ts:110` — `skills` ✅ (~110)
- `skills.ts:1-16` — `ConfigSkills.Info` ✅ (1-16)
- `config.ts:199-203` — `enterprise` ✅ (199-203)
- `config.ts:204-216` — `tool_output` ✅ (204-216)
- `truncate.ts:16-17` — `MAX_LINES`/`MAX_BYTES` ✅ (16-17)
- `truncate.ts:81-82` — config lookup ✅ (81-82)
- `config.ts:225-228` — `tail_turns` ✅ (225-228)
- `compaction.ts:37` — `DEFAULT_TAIL_TURNS = 2` ✅ (~37)
- `compaction.ts:249` — tail_turns usage ✅ (249)
- `config.ts:229-231` — `preserve_recent_tokens` ✅ (229-231)
- `compaction.ts:136` — preserve_recent_tokens usage ✅ (~136)
- `config.ts:237-254` — experimental block ✅ (237-254)
- `provider.ts:77-78` — whitelist/blacklist ✅ (77-78)
- `provider.ts:84-86` — enterpriseUrl ✅ (84-86)
- `types.gen.ts:1234` — variant in AgentConfig ✅ (~1234)
- `types.gen.ts:1431` — redirectUri in McpOAuthConfig ✅ (~1431)
- `config.ts:232-234` — reserved ✅ (232-234)

## Summary

- **✅ Verified**: 12 claims (all undocumented features and the compaction reserved correction)
- **⚠️ Partially Correct**: 1 claim (whitelist/blacklist — description of precedence is correct, but "glob-style matching" is not accurate since the source uses exact string matching)
- **❌ Incorrect**: 1 sub-claim within the whitelist/blacklist section ("Patterns use glob-style matching" — source uses `Array.includes()` for exact matching)
- **⚠️ Potential Inferences**: 2 minor inferences (disable_paste_summary description, tool_output "affects all tools" generalization)
