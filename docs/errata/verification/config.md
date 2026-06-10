# Errata Verification Report: config

## ✅ Verified Claims

- **`logLevel` top-level config option** — Verified against `config.ts:103` (source reference correct) and confirmed truly undocumented as config option in official docs. The doc search cited `config.md` and `cli.md` — `logLevel` appears only as `--log-level` CLI flag in `cli.md:544`, not as a config key anywhere in official docs. ✅ Source accurate, doc search correct, claim verified.

- **`username` top-level config option** — Verified against `config.ts:149-151` (source reference correct). No `username` config key exists in `config.md` or `agents.md`. The `username` references found elsewhere (web.md, server.md, tui.md) refer to the server auth username or TUI display toggle, not the config option. ✅ Source accurate, doc search correct, claim verified.

- **`skills` top-level config option** — Verified against `config.ts:110` and `skills.ts:1-16` (source references correct). The `skills.ts` source confirms `paths` and `urls` sub-fields. No `"skills"` config option mentioned in `config.md` or `skills.md` (skills.md only documents `.opencode/skills/` directory-based skills). ✅ Source accurate, doc search correct, claim verified.

- **`enterprise` top-level config option** — Verified against `config.ts:199-203` (source reference correct). The `enterprise` key with `url` field is present in source. Config.md has `share.md` mentions of "enterprise" but no `enterprise` config key. ✅ Source accurate, doc search correct, claim verified.

- **`tool_output` top-level config option** — Verified against `config.ts:204-216` (source reference correct). `truncate.ts:16-17` confirms defaults (`MAX_LINES=2000`, `MAX_BYTES=50*1024`). `truncate.ts:81-82` confirms it reads `cfg?.tool_output?.max_lines` and `cfg?.tool_output?.max_bytes`. No mention in `config.md`. ✅ Source accurate, doc search correct, claim verified.

- **`compaction.tail_turns`** — Verified against `config.ts:225-228` (source reference correct). `compaction.ts:37` confirms `DEFAULT_TAIL_TURNS = 2`. `compaction.ts:249` confirms usage. No mention in `config.md` compaction section (only `auto`, `prune`, `reserved` documented). ✅ Source accurate, doc search correct, claim verified.

- **`compaction.preserve_recent_tokens`** — Verified against `config.ts:229-231` (source reference correct). `compaction.ts:136` confirms runtime use of the config value. No mention in official docs. ✅ Source accurate, doc search correct, claim verified.

- **`experimental.*` sub-options** — Verified against `config.ts:237-254` (source reference correct). Config.md `experimental` section (lines 732-745) shows only `"experimental": {}` placeholder with no sub-keys. Six sub-keys present in source (`disable_paste_summary`, `batch_tool`, `openTelemetry`, `primary_tools`, `continue_loop_on_deny`, `mcp_timeout`) are all undocumented in official docs. ✅ Source accurate, doc search correct, claim verified.

- **Provider `whitelist` and `blacklist`** — Verified against `provider.ts:1349-1350` (source reference correct) showing `configProvider?.blacklist.includes(modelID)` and `configProvider?.whitelist && !configProvider.whitelist.includes(modelID)` exact-match filtering. Also confirmed in SDK `ProviderConfig` v2 type at `types.gen.ts:1303-1304`. No mention in `config.md` or `providers.md`. ✅ Source accurate, doc search correct, claim verified.

- **Provider `enterpriseUrl` option** — Verified against `config/provider.ts:84-86` (source reference correct) showing `enterpriseUrl: Schema.optional(Schema.String).annotate({ description: "GitHub Enterprise URL for copilot authentication" })`. Also confirmed in SDK v2 `ProviderConfig.options` at `types.gen.ts:1311`. No mention in `config.md` or `providers.md`. ✅ Source accurate, doc search correct, claim verified.

- **Agent `variant` config option** — Verified against SDK v2 `types.gen.ts:1234` (source reference correct): `variant?: string  // Default model variant for this agent (applies only when using the agent's configured model).` No mention of `variant` as agent config field in `config.md` or `agents.md`. ✅ Source accurate, doc search correct, claim verified.

- **MCP OAuth `redirectUri` option** — Verified against SDK v2 `types.gen.ts:1431` (source reference correct): `redirectUri?: string  // OAuth redirect URI (default: http://127.0.0.1:19876/mcp/oauth/callback).` Official `mcp-servers.md` OAuth Options table (lines 264-269) lists `oauth`, `clientId`, `clientSecret`, `scope` — no `redirectUri`. ✅ Source accurate, doc search correct, claim verified.

## ✅ Verified Claims (Correction)

- **Compaction `reserved` default** — Verified against `config.ts:232-234`. The docs' compaction section (config.md lines 617-619) states `reserved` description as "Token buffer for compaction. Leaves enough window to avoid overflow during compaction" without specifying a default (unlike `auto` and `prune` which are explicitly annotated with `(default: true)`). Source shows `Schema.optional(NonNegativeInt)` with no default annotation — it is indeed an optional override with runtime-managed heuristic. ✅ Claim verified as correct.

## ⚠️ Partially Correct Claims

- **`logLevel` "only documented as a CLI flag"** — The claim that `logLevel` is "only documented as a CLI flag" is correct. However, the doc search citation `(searched: config.md, cli.md)` is somewhat narrow — `troubleshooting.md:14` also documents `--log-level` as a CLI flag. This does not change the accuracy of the claim but the search was not exhaustive. Minor ⚠️ for search breadth only; the feature IS undocumented as a config option.

- **`disable_paste_summary` inference note** — The errata says "(inferred from field name — schema lacks explicit annotation)" for `disable_paste_summary`. Source confirms: `config.ts:239` has `disable_paste_summary: Schema.optional(Schema.Boolean)` with NO `.annotate()` call, unlike the other experimental sub-options. The inference admission is honest and accurate. No factual error.

## ❌ Incorrect Claims

- **None found.** All claims in the errata are factually correct based on source code, official docs, and discovery JSON cross-referencing.

## ⚠️ Potential Inferences

- **`tool_output` affecting all tools** — The claim "These settings affect all tools (`bash`, `read`, `grep`, etc.)" is stated with an inline inference note "(Inference from truncation service being applied generically at the tool execution layer in `tool.ts:114` and `registry.ts:149`)". The errata acknowledges this as inference. The config schema annotation (config.ts:214-215) says "Thresholds for truncating tool output" without specifying scope. This is properly flagged as inference.

- **`disable_paste_summary` behavior** — The description "Skip the summary after pasting content" is properly flagged as inferred from the field name since the schema lacks explicit annotation. This is honest and appropriate.

## NEUTRALITY

This report is a neutral verification of facts. No revisions to the errata are suggested. All source references are accurate, all "undocumented" claims are confirmed by independent doc search, and all inference claims are properly flagged as such.
