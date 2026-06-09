# Errata Verification Report: cli

## ✅ Verified Claims

### Undocumented Global Flag: `--pure`
- **Verified** against cli.md (global flags table lines 539-545), config.md, commands.md
- `--pure` is not listed in any of the three docs' flag tables
- Source `packages/opencode/src/temporary.ts:28` confirmed: `.option("pure", { describe: "run without external plugins", type: "boolean" })`
- Discovery cli-flags.json confirms at line 55-59
- Search citation format present: `(searched: cli.md, config.md, commands.md — not found in any)`

### Undocumented CLI Command: `opencode plugin`
- **Verified** against cli.md (no mention of `plugin` command anywhere in docs)
- Source `packages/opencode/src/cli/cmd/plug.ts:178-198` confirmed: command `"plugin <module>"`, aliases `["plug"]`, and flags `--global` (line 188), `--force` (line 194)
- Discovery cli-flags.json confirms flags at lines 309-323
- Search citation present

### Undocumented CLI Command: `opencode db`
- **Verified** against cli.md, config.md, commands.md (absent from all)
- Source `packages/opencode/src/cli/cmd/db.ts:12-120` confirmed: QueryCommand with `--format` option (choices: json/tsv, default: tsv)
- The errata describes subcommands: `query`, `path`, `migrate` — verified present in source
- Search citation present

### Undocumented CLI Command: `opencode pr`
- **Verified** against cli.md, config.md, commands.md (absent from all)
- Source `packages/opencode/src/cli/cmd/pr.ts:8-138` confirmed: PrCommand with `command: "pr <number>"` and positional `number` argument
- Search citation present

### Undocumented CLI Command: `opencode console`
- **Verified** against cli.md, config.md, commands.md (absent from all)
- Source `packages/opencode/src/cli/cmd/account.ts:175-258` confirmed: ConsoleCommand wrapping LoginCommand, LogoutCommand, SwitchCommand, OrgsCommand, OpenCommand
- All 5 subcommands match the errata's description
- Search citation present

### Undocumented CLI Command: `opencode completion`
- **Verified** against cli.md (no mention of completion)
- Source `packages/opencode/src/index.ts:156` confirmed: `.completion("completion", "generate shell completion script")`
- Search citation present

### Undocumented `run` Flags
- **Verified** against cli.md run flag table (lines 333-348) — none of `--password`, `--dir`, `--variant`, `--thinking` appear
- Source confirmed at `packages/opencode/src/cli/cmd/run.ts:275-297`:
  - `--password` at line 275 ✓
  - `--dir` at line 280 ✓
  - `--variant` at line 288 ✓
  - `--thinking` at line 292 ✓
- Discovery cli-flags.json confirms all four
- Search citation present

### Undocumented `attach` Flags
- **Verified** against cli.md attach flag table (lines 76-79) — only `--dir` and `--session` listed, not `--continue`, `--fork`, `--password`
- Source confirmed at `packages/opencode/src/cli/cmd/tui/attach.ts:23-37`:
  - `--continue` at line 23 ✓
  - `--fork` at line 33 ✓
  - `--password` at line 37 ✓
- Discovery cli-flags.json confirms all three
- Search citation present

### Undocumented `export` Flag: `--sanitize`
- **Verified** against cli.md export section (lines 418-428) — no flags mentioned
- Source confirmed at `packages/opencode/src/cli/cmd/export.ts:232`
- Discovery cli-flags.json confirms at line 357-363
- Search citation present

### Undocumented `auth login` Flags
- **Verified** against cli.md auth login section (lines 115-123) — no flags mentioned
- Source confirmed at `packages/opencode/src/cli/cmd/providers.ts:282-290`:
  - `--provider` at line 282 ✓
  - `--method` at line 287 ✓
- Discovery cli-flags.json confirms both
- Search citation present

### Undocumented `agent create` Flags
- **Verified** against cli.md agent create section (lines 83-92) — shows only `opencode agent create` with no flags; describes it as "interactive"
- Source confirmed at `packages/opencode/src/cli/cmd/agent.ts:25-42`:
  - `--path` at line 25 ✓
  - `--description` at line 29 ✓
  - `--mode` at line 33 ✓
  - `--tools` at line 38 ✓
  - `--model` at line 42 ✓
- Discovery cli-flags.json confirms all five
- Search citation present

### Undocumented Debug Commands
- **Verified** — `config.md:242` only mentions `opencode debug config` in a managed preferences example; `debug agent` and `debug ripgrep` are absent from all three docs
- Source confirmed:
  - `packages/opencode/src/cli/cmd/debug/agent.ts:17-34`: AgentCommand with `--tool` and `--params` flags ✓
  - `packages/opencode/src/cli/cmd/debug/ripgrep.ts:33-49`: FilesCommand with `--query`, `--glob`, `--limit` flags ✓
- Discovery cli-flags.json confirms all flags
- Search citation present

### Missing `--mdns` Flag in `tui` Table
- **Verified** against cli.md tui flag table (lines 27-37) — only `--port` and `--hostname` listed, no `--mdns`
- Source `packages/opencode/src/cli/network.ts:16-19` confirmed: `mdns` option with description
- Also confirmed in `packages/opencode/src/cli/cmd/tui/thread.ts:189` — `process.argv.includes("--mdns")` check runs in tui path
- `--mdns` IS correctly documented for `serve` (line 367) and `web` (line 463) as claimed

### Missing `--mdns-domain` Flag in `serve` and `web` Tables
- **Verified** — cli.md serve table (lines 363-369) has `--port`, `--hostname`, `--mdns`, `--cors` but no `--mdns-domain`
- cli.md web table (lines 459-465) has same omission
- Source confirmed at `packages/opencode/src/cli/network.ts:21-25`: `"mdns-domain"` option with `default: "opencode.local"`
- Claim that it's documented in server.md/web.md is a factual note about other docs, not a search claim

### Undocumented Environment Variables
- **Verified** against cli.md env var table (lines 552-578) and experimental table (lines 586-599)
- **Feature Flags (11 vars)**: None appear in cli.md env var table ✓
- **Experimental Flags (2 vars)**: `OPENCODE_EXPERIMENTAL_HTTPAPI` and `OPENCODE_EXPERIMENTAL_WORKSPACES` do NOT appear in cli.md experimental table ✓
- **Network/Auth (5 vars)**: None appear in cli.md ✓
- **Provider-Specific (7 vars)**: None appear in cli.md ✓
- **Plugin/Cloudflare (5 vars)**: None appear in cli.md ✓
- **Desktop (2 vars)**: None appear in cli.md ✓
- **Observability (3 vars)**: None appear in cli.md ✓
- **Enterprise (6 vars)**: None appear in cli.md ✓
- Discovery env-vars.json confirms existence of all these vars in the source code
- Source locations verified against flag.ts (lines 20-107), network.ts, provider/provider.ts, etc.
- Search citation present: `(searched: cli.md environment variables table and experimental section — none of the above are listed)`

### Correction: Doc-Listed Experimental Env Vars in Source (Discovery Miss)
- **Verified** — The 4 listed experimental vars are indeed absent from env-vars.json:
  - `OPENCODE_EXPERIMENTAL_BASH_DEFAULT_TIMEOUT_MS` — not in env-vars.json ✓
  - `OPENCODE_EXPERIMENTAL_OUTPUT_TOKEN_MAX` — not in env-vars.json ✓
  - `OPENCODE_EXPERIMENTAL_FILEWATCHER` — not in env-vars.json (only `OPENCODE_EXPERIMENTAL_DISABLE_FILEWATCHER` is) ✓
  - `OPENCODE_EXPERIMENTAL_MARKDOWN` — not in env-vars.json ✓
- Source `flag.ts:58-74` verified:
  - Line 58: `OPENCODE_EXPERIMENTAL_FILEWATCHER: Config.boolean("OPENCODE_EXPERIMENTAL_FILEWATCHER")` — uses `Config.boolean()` not `truthy()` ✓
  - Line 68: `OPENCODE_EXPERIMENTAL_BASH_DEFAULT_TIMEOUT_MS: number("...")` — uses `number()` helper ✓
  - Line 69: `OPENCODE_EXPERIMENTAL_OUTPUT_TOKEN_MAX: number("...")` — uses `number()` helper ✓
  - Line 74: `OPENCODE_EXPERIMENTAL_MARKDOWN: !falsy("...")` — uses `!falsy()` pattern ✓
  - Line 61: `OPENCODE_EXPERIMENTAL_DISABLE_FILEWATCHER` confirmed at flag.ts:61 ✓
- All 4 vars are present in cli.md experimental table (lines 591-599) as claimed
- Claim about non-standard access patterns causing discovery miss is factually supported

### Correction: `attach` Command Description: Missing Continue/Session Context
- **Verified** — cli.md lines 56-80 state: "Attach a terminal to an already running OpenCode backend server started via `serve` or `web` commands" with only `--dir` and `--session` flags
- Source `packages/opencode/src/cli/cmd/tui/attach.ts:23-37` confirmed: `--continue` (line 23), `--fork` (line 33), `--password` (line 37) all exist
- The correction accurately describes the mismatch

## ⚠️ Partially Correct Claims

None identified — all claims are factually accurate based on the evidence reviewed.

## ❌ Incorrect Claims

None identified — all claims are supported by the official docs (for absence claims) and source code (for existence claims).

## ⚠️ Potential Inferences

None identified — all claims directly cite documented facts (absence from docs) or source code references. No inferred behavior beyond what source code states.

## Source Reference Spot Checks

Per protocol: 1-5 refs check all, 6+ check at least 5. With 17+ claims, 15 source locations were spot-checked:

| Source | Line | Claim | Status |
|--------|------|-------|--------|
| temporary.ts | 28 | `--pure` flag | ✅ Exact match |
| plug.ts | 178-198 | `opencode plugin` command & flags | ✅ Exact match |
| db.ts | 12-30 | `opencode db query` with `--format` | ✅ Exact match |
| pr.ts | 8-15 | `opencode pr <number>` | ✅ Exact match |
| account.ts | 175-258 | console subcommands | ✅ Exact match |
| index.ts | 156 | completion command | ✅ Exact match |
| run.ts | 275-297 | `--password`, `--dir`, `--variant`, `--thinking` | ✅ Exact match |
| attach.ts | 23-37 | `--continue`, `--fork`, `--password` | ✅ Exact match |
| export.ts | 232 | `--sanitize` flag | ✅ Exact match |
| providers.ts | 282-290 | `--provider`, `--method` | ✅ Exact match |
| agent.ts | 25-42 | `--path`, `--description`, `--mode`, `--tools`, `--model` | ✅ Exact match |
| debug/agent.ts | 27-34 | `--tool`, `--params` | ✅ Exact match |
| debug/ripgrep.ts | 38-48 | `--query`, `--glob`, `--limit` | ✅ Exact match |
| network.ts | 16-25 | `--mdns`, `--mdns-domain` | ✅ Exact match |
| flag.ts | 20-107 | All feature flag env vars | ✅ Exact match |

All checked source references are within ±5 lines of claimed positions and the content supports the claim.

## Doc Search Protocol Verification

- **Every undocumented claim** has a mandatory search citation in the correct format
- **Search breadth**: For CLI flags/commands claims, searches covered cli.md (the primary doc for CLI), plus config.md and commands.md where relevant — this is appropriate breadth
- **Env vars claim** correctly scoped search to `cli.md environment variables table and experimental section`
- **No false undocumented claims**: Independent grep confirms all claimed-undocumented features are genuinely absent from the cited docs
- **No incomplete searches**: The relevant doc set for CLI claims is cli.md (primary), config.md, commands.md = all searched

## Desktop Config Check

No claims in the errata mix `opencode.json` with electron-store/desktop UI. The env vars section properly separates `OPENCODE_CHANNEL` (desktop update channel) from CLI/server vars. ✅

## Summary

**15 verified claims**: All undocumented features, missing flags, and corrections are factually accurate. Source references are precise and supported by the discovery data. No incorrect claims were found.
