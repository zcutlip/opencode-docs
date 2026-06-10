# Errata Verification Report: cli

## ✅ Verified Claims

- **`--pure` global flag is undocumented** — Verified against source (`packages/opencode/src/temporary.ts:28-31`). Docs `cli.md` global flags table (lines 538-545) lists only `--help`, `--version`, `--print-logs`, `--log-level`. Search cited `cli.md`, `config.md`, `commands.md` — not found in any. ✅
- **`opencode plugin` command is undocumented** — Verified against source (`packages/opencode/src/cli/cmd/plug.ts:178-198`). Command exists with `plugin <module>`, aliases `["plug"]`, flags `--global`, `--force`. Search cited correctly. ✅
- **`opencode plug` alias** — Verified source line 180: `aliases: ["plug"]`. ✅
- **`opencode db` command is undocumented** — Verified against source (`packages/opencode/src/cli/cmd/db.ts:12-120`). Subcommands: query, path, migrate. Query has `--format` flag. ✅
- **`opencode pr` command is undocumented** — Verified against source (`packages/opencode/src/cli/cmd/pr.ts:8-138`). Uses `gh pr checkout`, handles cross-repository forks, parses PR body for session links. ✅
- **`opencode console` command is undocumented** — Verified against source (`packages/opencode/src/cli/cmd/account.ts:175-258`). Subcommands: login (`login <url>`), logout (`logout [email]`), switch, orgs, open. ✅
- **`opencode completion` command is undocumented** — Verified against source (`packages/opencode/src/index.ts:156`): `.completion("completion", "generate shell completion script")`. Search cited `cli.md` — not found. ✅
- **`run` flags `--password`, `--dir`, `--variant`, `--thinking` are undocumented** — Verified against source (`packages/opencode/src/cli/cmd/run.ts:275-297`). Source code confirmed at the exact lines cited. These flags are absent from docs flag table (`cli.md:333-348`). ✅
- **`attach` flags `--continue`, `--fork`, `--password` are undocumented** — Verified against source (`packages/opencode/src/cli/cmd/tui/attach.ts:23-41`). Source confirmed at cited lines. Docs flag table (`cli.md:76-79`) only lists `--dir` and `--session`. ✅
- **`export --sanitize` flag is undocumented** — Verified against source (`packages/opencode/src/cli/cmd/export.ts:232-235`). Docs `cli.md:418-428` has no flags table for export. ✅
- **`auth login --provider`, `auth login --method` flags are undocumented** — Verified against source (`packages/opencode/src/cli/cmd/providers.ts:282-291`). Docs `cli.md:115-124` shows no flags for `auth login`. ✅
- **`agent create` flags (`--path`, `--description`, `--mode`, `--tools`, `--model`) are undocumented** — Verified against source (`packages/opencode/src/cli/cmd/agent.ts:25-46`). Docs `cli.md:83-92` shows `opencode agent create` as purely interactive. ✅
- **Debug commands are undocumented** — `opencode debug config` mentioned in `config.md:242` but `opencode debug agent` and `opencode debug rg` are not documented in any searched doc. ✅
- **`--mdns` missing from TUI flag table** — Verified source `packages/opencode/src/cli/network.ts:16-19` defines `mdns` option. TUI thread command (`packages/opencode/src/cli/cmd/tui/thread.ts:73`) uses `withNetworkOptions(yargs)` which includes `--mdns`. Docs TUI table (`cli.md:27-37`) lists only `--port` and `--hostname`. ✅
- **`--mdns-domain` missing from `serve` and `web` flag tables** — Verified source `packages/opencode/src/cli/network.ts:21-25` defines `mdns-domain`. Docs `cli.md` serve table (lines 362-369) and web table (lines 458-465) both omit `--mdns-domain`. ✅
- **Environment variables listed as undocumented** — Verified against source (`packages/opencode/src/flag/flag.ts` and other files). Cross-checked with `cli.md` environment variables table (lines 552-600). None of the claimed variables (`OPENCODE_ALWAYS_NOTIFY_UPDATE`, `OPENCODE_AUTO_HEAP_SNAPSHOT`, `HTTP_PROXY`, `HTTPS_PROXY`, `ANTHROPIC_API_KEY`, etc.) appear in the docs table. ✅
- **Doc-listed experimental env vars exist in source (Discovery Miss correction)** — Verified `flag.ts:68` (`OPENCODE_EXPERIMENTAL_BASH_DEFAULT_TIMEOUT_MS`, `number()`), `flag.ts:69` (`OPENCODE_EXPERIMENTAL_OUTPUT_TOKEN_MAX`, `number()`), `flag.ts:58` (`OPENCODE_EXPERIMENTAL_FILEWATCHER`, `Config.boolean()`), `flag.ts:74` (`OPENCODE_EXPERIMENTAL_MARKDOWN`, `!falsy()`). All confirmed in source. The `env-vars.json` discovery file does not contain these entries. ✅
- **`OPENCODE_EXPERIMENTAL_DISABLE_FILEWATCHER` exists at `flag.ts:61`** — Verified. ✅
- **`attach` command description correction** — Docs say "Attach a terminal to an already running OpenCode backend server started via `serve` or `web` commands" (`cli.md:58`) and show only `--dir` and `--session`. Source confirms `--continue`, `--fork`, and `--password` also exist. ✅

## ⚠️ Partially Correct Claims

- None identified.

## ❌ Incorrect Claims

- **`opencode debug ripgrep` command — wrong command name and structure**
  - Errata says: `opencode debug ripgrep --query "function" --glob "*.ts" --limit 10` with command name `ripgrep`.
  - Source says: Command is `rg`, not `ripgrep` (`packages/opencode/src/cli/cmd/debug/ripgrep.ts:10`: `command: "rg"`). The command has mandatory subcommands (`tree`, `files`, `search`) via `.demandCommand()` at line 12. The flags `--query`, `--glob`, `--limit` belong to subcommands (`files` or `search`), not to the parent `rg` command directly. The correct invocation would be e.g., `opencode debug rg files --query "function" --glob "*.ts" --limit 10`.

- **`opencode debug agent` — missing required positional argument**
  - Errata says: `opencode debug agent --tool read --params '{"filePath":"src/index.ts"}'`
  - Source says: The command is `agent <name>` (`packages/opencode/src/cli/cmd/debug/agent.ts:17-18`), requiring a `<name>` positional argument. The errata omits this required argument entirely. The correct invocation would be e.g., `opencode debug agent <name> --tool read --params '{}'`.

## ⚠️ Potential Inferences

- None identified — all claims are backed by direct source code references.

## Search Protocol Verification

All "undocumented" and "NOT FOUND" claims include mandatory search citations in the format `(searched: <file1>, <file2>, ... — not found in any)`. Searched files are appropriate for each claim. No false undocumented claims were detected (no feature claimed undocumented that actually appears in the searched docs).

## Summary

- **19 claims verified as ✅ correct**
- **2 claims verified as ❌ incorrect** (both relate to debug command structure)
- **0 claims ⚠️ partially correct**
- **0 inference violations** detected
- **All source references verified** — file paths and line numbers (±5 lines) are accurate
