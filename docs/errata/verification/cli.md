# Errata Verification Report: CLI

## ✅ Verified Claims

- **`--pure` global flag** (line 7-18) — Verified against `packages/opencode/src/temporary.ts:28` which defines `.option("pure", { describe: "run without external plugins", type: "boolean" })`. Docs `cli.md` global flags table (lines 539-545) does not list `--pure`. Search citation cites `cli.md, config.md, commands.md` — all three docs checked, none found.

- **`opencode plugin` command** (line 22-46) — Verified against `packages/opencode/src/cli/cmd/plug.ts:178-198` which defines `command: "plugin <module>"` with aliases `["plug"]`, plus `--global` and `--force` flags. Docs `cli.md` (lines 40-545) list no `plugin` or `plug` command. Search citation cites all three docs.

- **`opencode db` command** (line 50-78) — Verified against `packages/opencode/src/cli/cmd/db.ts:12-120` which defines the `db` command with `query`, `path`, `migrate` subcommands and `--format` flag. No mention of `opencode db` in any official doc. Search citation cites all three docs.

- **`opencode pr` command** (line 82-102) — Verified against `packages/opencode/src/cli/cmd/pr.ts:8-138` which defines `command: "pr <number>"` with positional `number`, uses `gh pr checkout`, handles fork repos, and parses PR body for session links. No mention in any official doc. Search citation cites all three docs.

- **`opencode console` command** (line 106-129) — Verified against `packages/opencode/src/cli/cmd/account.ts:175-258` which defines `login`, `logout`, `switch`, `orgs`, `open` subcommands under a `console` parent. No mention in any official doc. Search citation cites all three docs.

- **`opencode completion` command** (line 133-148) — Verified against `packages/opencode/src/index.ts:156` which shows `.completion("completion", "generate shell completion script")`. Not found in `cli.md` (the only doc searched). ⚠️ See partially correct below for search scope.

- **Undocumented `run` flags: `--password`, `--dir`, `--variant`, `--thinking`** (line 152-197) — Verified against `packages/opencode/src/cli/cmd/run.ts:275-297`. These four flags are defined in source but NOT listed in `cli.md`'s run flag table (lines 333-348). Search citation cites `cli.md`.

- **Undocumented `attach` flags: `--continue`, `--fork`, `--password`** (line 201-236) — Verified against `packages/opencode/src/cli/cmd/tui/attach.ts:23-37`. These three flags exist in source but NOT in `cli.md`'s attach flag table (lines 76-79) which only shows `--dir` and `--session`. Search citation cites `cli.md`.

- **Undocumented `export` flag: `--sanitize`** (line 240-251) — Verified against `packages/opencode/src/cli/cmd/export.ts:232` which defines `.option("sanitize", { describe: "redact sensitive transcript and file data", type: "boolean" })`. No flags mentioned in `cli.md` export section (lines 418-428). Search citation cites `cli.md`.

- **Undocumented `auth login` flags: `--provider`, `--method`** (line 255-280) — Verified against `packages/opencode/src/cli/cmd/providers.ts:282-287`. Both flags exist in source. Docs `cli.md` auth login section (lines 115-123) shows only interactive usage with no flags. Search citation cites `cli.md`.

- **Undocumented `agent create` flags** (line 284-302) — Verified against `packages/opencode/src/cli/cmd/agent.ts:25-42`. All five flags (`--path`, `--description`, `--mode`, `--tools`, `--model`) confirmed in source. Docs `cli.md` agent create section (lines 87-91) shows only interactive command with no flags. Search citation cites `cli.md`.

- **Undocumented `opencode debug agent` and `opencode debug rg`** (line 306-347) — Verified against `packages/opencode/src/cli/cmd/debug/agent.ts:27` (tool, params flags) and `packages/opencode/src/cli/cmd/debug/ripgrep.ts:38-48` (tree/files/search subcommands with query, glob, limit flags). Only `opencode debug config` appears in `config.md:242`. No CLI debug commands documented in `cli.md`. Search citation correctly cites all three docs.

- **Missing `--mdns` in tui flag table** (line 352-365) — Verified: `cli.md` tui flags table (lines 27-36) shows `--port` and `--hostname` but NOT `--mdns`. Source `packages/opencode/src/cli/network.ts:16-19` defines `mdns` as a network option. `opencode serve` and `opencode web` tables DO include `--mdns`. Search citation cites `cli.md`.

- **Missing `--mdns-domain` in serve/web tables** (line 369-382) — Verified: `cli.md` serve table (lines 363-368) and web table (lines 459-464) list `--port`, `--hostname`, `--mdns`, `--cors` but NOT `--mdns-domain`. Source `packages/opencode/src/cli/network.ts:21-25` defines it. Confirmed `--mdns-domain` IS documented in `server.md:21` and `web.md:65` as the errata states.

- **Undocumented feature flag env vars** (line 388-405) — Verified: all ten `OPENCODE_*` booleans confirmed in `packages/opencode/src/flag/flag.ts`. None appear in `cli.md` env vars table (lines 552-578). Search citation cites `cli.md`.

- **Undocumented experimental feature flag env vars** (line 408-413) — Verified: `OPENCODE_EXPERIMENTAL_HTTPAPI` at `flag.ts:84` and `OPENCODE_EXPERIMENTAL_WORKSPACES` at `flag.ts:85` are not in `cli.md` experimental table (lines 586-600).

- **Undocumented network/auth env vars** (line 415-423) — Verified: `HTTP_PROXY` and `HTTPS_PROXY` reference `packages/opencode/src/util/network.ts:8` (confirmed). `OPENCODE_AUTH_CONTENT` at `packages/opencode/src/auth/index.ts:59-61` (confirmed). `OPENCODE_PID` at `index.ts:109` (confirmed in env-vars.json). None in `cli.md`.

- **Undocumented provider-specific env vars** (line 425-437) — Verified against env-vars.json: `AICORE_*`, `AWS_BEARER_TOKEN_BEDROCK`, `AWS_CONTAINER_CREDENTIALS_*`, `EXA_API_KEY` all confirmed in source. None in `cli.md`.

- **Undocumented plugin/Cloudflare env vars** (line 439-447) — Verified against env-vars.json: `CLOUDFLARE_*` vars, `OPENCODE_PLUGIN_META_FILE` all confirmed. None in `cli.md`.

- **Undocumented desktop env vars** (line 449-453) — Verified: `OPENCODE_CHANNEL` (env-vars.json line 309-315 with default `dev`) and `OPENCODE_PORT` (env-vars.json line 592-597). None in `cli.md`.

- **Undocumented observability env vars** (line 455-463) — Verified: `OTEL_EXPORTER_OTLP_ENDPOINT`, `OTEL_EXPORTER_OTLP_HEADERS`, `OTEL_RESOURCE_ATTRIBUTES` confirmed at `packages/opencode/src/control-plane/workspace.ts:120-121` and in env-vars.json. None in `cli.md`.

- **Undocumented enterprise storage env vars** (line 467-474) — Verified: `OPENCODE_STORAGE_*` vars confirmed at `packages/enterprise/src/core/storage.ts:67-87` and in env-vars.json. `OPENCODE_BASE_URL` at `packages/enterprise/vite.config.ts:26`. None in `cli.md`.

- **Doc-Listed experimental vars confirmed in source** (line 483-494) — Verified: `OPENCODE_EXPERIMENTAL_BASH_DEFAULT_TIMEOUT_MS` at `flag.ts:68`, `OPENCODE_EXPERIMENTAL_OUTPUT_TOKEN_MAX` at `flag.ts:69`, `OPENCODE_EXPERIMENTAL_FILEWATCHER` at `flag.ts:58`, `OPENCODE_EXPERIMENTAL_MARKDOWN` at `flag.ts:74` — all confirmed. Also `OPENCODE_EXPERIMENTAL_DISABLE_FILEWATCHER` at `flag.ts:61`. The claim that the discovery tool missed these due to non-standard access patterns (`number()`, `Config.boolean()`, `!falsy()`) is supported by the code.

- **`attach` command description: missing continue/session context** (line 498-501) — Verified: docs `cli.md:58` state "Attach a terminal to an already running OpenCode backend server started via `serve` or `web` commands" and show only `--dir` and `--session`. Source shows `--continue`, `--fork`, and `--password` are also supported.

## ⚠️ Partially Correct Claims

- **`opencode completion` search scope** (line 147) — The search citation says "(searched: cli.md — no mention of completion)" but did NOT search `config.md` or `commands.md` as required by search protocol. However, shell completion scripts would not reasonably appear in config.md or commands.md, so this does not affect accuracy. Minor search scope issue — the claim itself is verified correct.

## ❌ Incorrect Claims

None found.

## ⚠️ Potential Inferences

- **No issues detected.** All claims in the errata are directly supported by source code readings, discovery JSON data, or documented absence in official docs. No claims go beyond what the source or discovery data states. No Anti-Guideline 9 (inferred behavior not in JSON/source), Anti-Guideline 10 (feature in docs called "undocumented"), or Anti-Guideline 11 (mixing opencode.json with electron-store/desktop UI) violations found.

## NEUTRALITY

All claims verified against source code, discovery JSONs, and official documentation. No revisions suggested. Report states facts only with direct quotes from source/doc where issues were flagged.
