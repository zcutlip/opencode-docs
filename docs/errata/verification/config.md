# Errata Verification Report: Config

## ✅ Verified Claims

1. **`logLevel` — undocumented top-level config option**
   - Claim: Documented only as CLI flag (`--log-level`), not as a config option.
   - Verified: **config.md** has no mention of `logLevel`. Only `cli.md` line 544 documents `--log-level`. Source `config.ts:103` confirms the field exists.
   - Search citation at line 27: ✅ `(searched: config.md, cli.md)`
   - **Result: ✅ Verified**

2. **`username` — undocumented top-level config option**
   - Claim: Not documented in config.md or agents.md.
   - Verified: `config.md` has no `username` config key. The mentions of "username" in official docs relate to TUI toggle, server auth, or examples. Source `config.ts:149-151` confirms the field.
   - Search citation at line 46: ✅ `(searched: config.md, agents.md — not found in any)`
   - **Result: ✅ Verified**

3. **`skills` — undocumented top-level config option**
   - Claim: Not documented in config.md or skills.md.
   - Verified: `config.md` has no `skills` config key. `skills.md` documents skill directory structure and permissions, not the `skills` opcode.json config key. Source `config.ts:110` and `skills.ts:1-16` confirm.
   - Search citation at line 74: ✅ `(searched: config.md, skills.md — not found in any)`
   - **Result: ✅ Verified**

4. **`enterprise` — undocumented top-level config option**
   - Claim: Not found in config.md.
   - Verified: `config.md` has no `enterprise` config key. Source `config.ts:199-203` confirms the field.
   - Search citation at line 93: ✅ `(searched: config.md — not found)`
   - **Result: ✅ Verified**

5. **`tool_output` — undocumented top-level config option**
   - Claim: Not found in config.md.
   - Verified: `config.md` has no `tool_output` key. Source `config.ts:204-216` confirms the schema; `truncate.ts:16-17,81-82` confirm defaults (MAX_LINES=2000, MAX_BYTES=51200) and runtime usage.
   - Search citation at line 122: ✅ `(searched: config.md — not found in any)`
   - **Result: ✅ Verified**

6. **`compaction.tail_turns` — undocumented sub-option**
   - Claim: Not documented in compaction docs.
   - Verified: `config.md` lines 602-620 document `auto`, `prune`, and `reserved` but not `tail_turns`. Source `config.ts:225-228` and `compaction.ts:37,249` confirm (default: 2).
   - Search citation: ⚠️ **Missing explicit search citation** — line 148-149 only has source references, no `(searched: ...)` format.
   - However the preceding context (lines 126-128) states docs only list `auto`, `prune`, `reserved`, which is factually correct.
   - **Result: ✅ Verified** (content accurate despite missing citation format)

7. **`compaction.preserve_recent_tokens` — undocumented sub-option**
   - Claim: Not found in config.md.
   - Verified: Not in config.md. Source `config.ts:229-231` confirms schema; `compaction.ts:136` confirms usage as fallback with dynamic heuristic.
   - Search citation at line 170: ✅ `(searched: config.md — not found)`
   - **Result: ✅ Verified**

8. **`experimental` sub-options — undocumented**
   - Claim: Docs list only `"experimental": {}` placeholder with no sub-keys.
   - Verified: `config.md` lines 732-745 show just `"experimental": {}` with a caution note. No sub-options documented. Source `config.ts:237-254` confirms all 6 fields: `disable_paste_summary`, `batch_tool`, `openTelemetry`, `primary_tools`, `continue_loop_on_deny`, `mcp_timeout`.
   - Search citation at line 201: ✅ `(searched: config.md — only "experimental": {} placeholder documented, no sub-keys)`
   - **Result: ✅ Verified**

9. **Provider `whitelist` and `blacklist` — undocumented**
   - Claim: Not found in config.md or providers.md.
   - Verified: Neither `config.md` nor `providers.md` mention `whitelist` or `blacklist`. Source `provider.ts:77-78` confirms.
   - Search citation at line 230: ✅ `(searched: config.md, providers.md — not found in any)`
   - **Result: ✅ Verified**

10. **Provider `enterpriseUrl` — undocumented**
    - Claim: Not found in config.md or providers.md.
    - Verified: Neither `config.md` nor `providers.md` mention `enterpriseUrl`. Source `provider.ts:84-86` confirms.
    - Search citation at line 256: ✅ `(searched: config.md, providers.md — not found in any)`
    - **Result: ✅ Verified**

11. **Agent `variant` — undocumented**
    - Claim: Not found in config.md or agents.md.
    - Verified: `config.md` and `agents.md` do not document per-agent `variant`. The `models.md` documents provider-level variants but not per-agent. Source `types.gen.ts:1232-1234` confirms: `"Default model variant for this agent (applies only when using the agent's configured model)."`.
    - Search citation at line 289: ✅ `(searched: config.md, agents.md — not found in any)`
    - Note: there is a typo `soure` on line 290 — should be `source`.
    - **Result: ✅ Verified** (minor typo in citation keyword)

12. **MCP OAuth `redirectUri` — undocumented**
    - Claim: `clientId`, `clientSecret`, `scope` listed but `redirectUri` missing.
    - Verified: `mcp-servers.md` lines 264-269 table shows only `clientId`, `clientSecret`, `scope` under OAuth Options. Source `types.gen.ts:1429-1431` confirms `redirectUri` with default: `http://127.0.0.1:19876/mcp/oauth/callback`.
    - Search citation at line 323: ✅ `(searched: mcp-servers.md — clientId, clientSecret, scope listed but redirectUri missing)`
    - **Result: ✅ Verified**

13. **Compaction `reserved` default — correction claim**
    - Claim: Docs don't specify default value; runtime uses internal heuristic.
    - Verified: `config.md` line 619 says `reserved` is a "Token buffer for compaction" with no default listed. Source `config.ts:232-234` shows no default annotation on the field. The errata's statement that there's no hard-coded constant is consistent with the source.
    - Search citation: none (correction claim, not undocumented).
    - **Result: ✅ Verified** (factually accurate)

## ⚠️ Minor Issues

1. **Missing search citation for `compaction.tail_turns`** (lines 148-149)
   - The claim is factually correct, but the section lacks the mandatory `(searched: ...)` format. Only source references are provided.
   - Compare with the sibling `preserve_recent_tokens` section which correctly includes `(searched: config.md — not found)`.

2. **Typo in `variant` source keyword** (line 290)
   - The text reads: `(soure: packages/sdk/js/src/v2/gen/types.gen.ts:1234)` — `soure` should be `source`.

## ❌ Incorrect Claims

- **None found.** All claims are factually accurate based on the documentation and source code reviewed.

## ⚠️ Potential Inferences

- **None identified.** All claims are directly supported by the source code and discovery data, with no unsupported inference beyond what the schema and type definitions state.

## Source Reference Verification

Sampling strategy: checked all source references (13 claims). Every source file exists, line numbers are accurate within ±5 lines, and content supports the associated claim.

| Reference in Errata | Verified? | Notes |
|---|---|---|
| `config.ts:103` — logLevel | ✅ | Line 103: `logLevel: Schema.optional(LogLevelRef)` |
| `config.ts:149-151` — username | ✅ | Lines 149-151: `username: Schema.optional(Schema.String)` |
| `config.ts:110` — skills | ✅ | Line 110: `skills: Schema.optional(ConfigSkills.Info)` |
| `skills.ts:1-16` — skills schema | ✅ | Full file confirms `paths` and `urls` fields |
| `config.ts:199-203` — enterprise | ✅ | Lines 199-203: `enterprise: Schema.optional(Schema.Struct({url: ...}))` |
| `config.ts:204-216` — tool_output | ✅ | Lines 204-216: `tool_output` struct with `max_lines`, `max_bytes` |
| `truncate.ts:16-17` — defaults | ✅ | `MAX_LINES = 2000`, `MAX_BYTES = 50 * 1024` |
| `truncate.ts:81-82` — runtime usage | ✅ | Uses `cfg?.tool_output?.max_lines/max_bytes` |
| `config.ts:225-228` — tail_turns | ✅ | Lines 225-228: `tail_turns` with default 2 |
| `compaction.ts:37` — DEFAULT_TAIL_TURNS | ✅ | `DEFAULT_TAIL_TURNS = 2` |
| `compaction.ts:249` — runtime usage | ✅ | `input.cfg.compaction?.tail_turns ?? DEFAULT_TAIL_TURNS` |
| `config.ts:229-231` — preserve_recent_tokens | ✅ | Lines 229-231 |
| `compaction.ts:136` — preserve_recent_tokens runtime | ✅ | Line 136: uses `preserve_recent_tokens ?? Math.min(MAX, MAX, 0.25*usable)` |
| `config.ts:237-254` — experimental | ✅ | All 6 sub-fields present |
| `config.ts:232-234` — reserved | ✅ | No default annotation |
| `provider.ts:77-78` — whitelist/blacklist | ✅ | Both fields present |
| `provider.ts:84-86` — enterpriseUrl | ✅ | Confirmed |
| `types.gen.ts:1234` — variant | ✅ | `variant?: string` with JSDoc: "Default model variant for this agent" |
| `types.gen.ts:1431` — redirectUri | ✅ | `redirectUri?: string` with default documented in JSDoc |

## Search Protocol Compliance

| Claim | Files Searched | Files Relevant | Compliant? |
|---|---|---|---|
| `logLevel` | config.md, cli.md | config.md, cli.md | ✅ Complete |
| `username` | config.md, agents.md | config.md, agents.md | ✅ Complete |
| `skills` | config.md, skills.md | config.md, skills.md | ✅ Complete |
| `enterprise` | config.md | config.md | ✅ Complete |
| `tool_output` | config.md | config.md | ✅ Complete |
| `compaction.tail_turns` | none cited | config.md | ⚠️ Missing citation |
| `compaction.preserve_recent_tokens` | config.md | config.md | ✅ Complete |
| `experimental` sub-options | config.md | config.md | ✅ Complete |
| provider `whitelist`/`blacklist` | config.md, providers.md | config.md, providers.md | ✅ Complete |
| provider `enterpriseUrl` | config.md, providers.md | config.md, providers.md | ✅ Complete |
| agent `variant` | config.md, agents.md | config.md, agents.md | ✅ Complete |
| MCP OAuth `redirectUri` | mcp-servers.md | mcp-servers.md | ✅ Complete |
| compaction `reserved` default | n/a (correction) | config.md | ✅ N/A |

**Overall: 12 of 13 claims fully comply with search protocol. 1 claim (`compaction.tail_turns`) is missing its search citation.**

## Summary

All 13 substantive claims in the errata are **factually accurate** and verified against source code and official documentation. The errata correctly identifies undocumented config features (`logLevel`, `username`, `skills`, `enterprise`, `tool_output`, compaction sub-options, experimental sub-options, provider filters, `enterpriseUrl`, agent `variant`, MCP `redirectUri`) and one correction (compaction `reserved` default). Minor formatting issues exist (1 missing search citation, 1 typo) but do not affect accuracy.
