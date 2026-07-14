# CLI Errata

Analysis of the OpenCode CLI against official docs (`cli.md`, `config.md`, `commands.md`) uncovers undocumented subcommand flags and several environment variables present in the source but missing from the documentation. Source locations are drawn from discovery JSONs at `/tmp/opencode-discovery/cli-flags.json` and `/tmp/opencode-discovery/env-vars.json`.

---

## Undocumented `tui` Flags: Mini Interface and Permissions

The `opencode tui` command (and `opencode [project]` default) supports several flags absent from the documented flag table — both for the mini interactive interface and for permission bypassing.

| Flag | Type | Description |
| ---- | ---- | ----------- |
| `--mini` | boolean | Start the minimal interactive interface |
| `--replay` | boolean | (rejected at runtime — replay is enabled by default; use `--no-replay` to disable) |
| `--no-replay` | boolean | Disable mini session history replay on resume and after resize |
| `--replay-limit` | number | Cap visible mini replay to the newest N messages |
| `--demo` | boolean | (hidden flag, no description in source) |
| `--yolo` | boolean | (hidden flag, no description — auto-approves all permissions) |
| `--dangerously-skip-permissions` | boolean | (hidden flag, no description — bypasses permission system entirely) |

```bash
opencode --mini
opencode --mini --replay --replay-limit 50
```

The `--mini` flag launches a compact single-pane interface instead of the full TUI layout. The `--replay` flag is defined as `hidden: true` with no `describe` field and is explicitly rejected at runtime ("--replay is not supported; replay is enabled by default"). Use `--no-replay` to disable replay. The `--demo` flag is defined as `hidden: true` with no description. The `--yolo` and `--dangerously-skip-permissions` flags are permission-adjacent — see the [permissions errata](/docs/errata/permissions) for details.

(searched: cli.md tui flags table — not found in any)
(source: packages/opencode/src/cli/cmd/tui.ts:107-142)

---

## Undocumented `attach` Flags: Mini Interface

The `opencode attach` command supports the same mini interface flags as the `tui` command, but they are missing from the documented flag table.

| Flag | Type | Description |
| ---- | ---- | ----------- |
| `--mini` | boolean | Start the minimal interactive interface |
| `--replay` | boolean | (rejected at runtime — replay is enabled by default; use `--no-replay` to disable) |
| `--no-replay` | boolean | Disable mini session history replay on resume and after resize |
| `--replay-limit` | number | Cap visible mini replay to the newest N messages |

```bash
opencode attach http://localhost:4096 --mini --no-replay
```

(searched: cli.md attach flags table — not found in any)
(source: packages/opencode/src/cli/cmd/attach.ts:45-58)

---

## Undocumented `run` Flags: Interactive, Replay, Demo, Mini, and Permissions

The `opencode run` command supports several flags absent from its documented flag table.

| Flag | Type | Description |
| ---- | ---- | ----------- |
| `--interactive` | boolean | Run in direct interactive split-footer mode (alias: `-i`) |
| `--replay` | boolean | Replay interactive session history on resume and after resize (use `--no-replay` to disable) |
| `--replay-limit` | number | Cap visible interactive replay to the newest N messages |
| `--demo` | boolean | Enable direct interactive demo slash commands; pass one as the message to run it immediately |
| `--mini` | boolean | (hidden — no description in source) |
| `--yolo` | boolean | (hidden — no description; auto-approves all permissions) |
| `--dangerously-skip-permissions` | boolean | (hidden — no description; bypasses permission system entirely) |

```bash
opencode run --interactive "Fix the build"
opencode run --replay --replay-limit 30 "Fix the build"
opencode run --demo /analyze "Run analysis"
opencode run --yolo "Do dangerous things"
```

The `--interactive` flag launches a split-footer interactive mode (like the TUI but inline). It has a short alias `-i`.

The `--yolo` and `--dangerously-skip-permissions` flags are hidden (no `describe` field) and have no description. They are related to the permission system — see the [permissions errata](/docs/errata/permissions) for details on how `--dangerously-skip-permissions` bypasses the permission approval system. (source: packages/opencode/src/cli/cmd/run.ts:236-255)

(searched: cli.md run flags table — not found in any)
(source: packages/opencode/src/cli/cmd/run.ts:220-257)

---

## Undocumented CLI Command: `opencode console`

Manage OpenCode cloud console accounts. Completely absent from the documentation.

```bash
opencode console login <url>      # Log in to a console server
opencode console logout [email]   # Log out from console
opencode console switch           # Switch active org
opencode console orgs             # List organizations
opencode console open             # Open active console account in browser
```

### Subcommands

| Subcommand | Description |
| ---------- | ----------- |
| `login`    | Log in to a console server at `<url>` |
| `logout`   | Log out; optionally specify account email |
| `switch`   | Switch active organization |
| `orgs`     | List organizations for all linked accounts |
| `open`     | Open active console account in the browser |

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/cli/cmd/account.ts)

---

## Undocumented CLI Command: `opencode completion`

Generate shell completion scripts for bash, zsh, and fish.

```bash
opencode completion              # Print completion script
```

Pipe the output to your shell's completion directory or source it directly. For example, for zsh:

```bash
opencode completion > /usr/local/share/zsh/site-functions/_opencode
```

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/index.ts:80)

---

## Undocumented Debug Commands

The `opencode debug` command tree includes subcommands that are not documented in any official doc (except a single mention of `opencode debug config` in `config.md`).

### `opencode debug agent`

Test an agent tool invocation with given parameters.

```bash
opencode debug agent <name> --tool read --params '{"filePath":"src/index.ts"}'
```

`<name>` is the name of the agent to debug.

| Flag     | Type   | Description |
| -------- | ------ | ----------- |
| `--tool`  | string | Tool name |
| `--params` | string | JSON parameters for the tool |

(source: packages/opencode/src/cli/cmd/debug/agent.ts)

### `opencode debug rg <subcommand>`

Debug ripgrep text search with subcommands: `tree`, `files`, `search`.

```bash
opencode debug rg files --query "function" --glob "*.ts" --limit 10
opencode debug rg search --query "pattern" --glob "*.ts"
opencode debug rg tree --glob "*.ts"
```

Flags belong to subcommands, not the parent `rg` command. Common flags include:

| Flag      | Type   | Description          |
| --------- | ------ | -------------------- |
| `--query` | string | Search pattern       |
| `--glob`  | string | File glob pattern    |
| `--limit` | number | Max results          |

(source: packages/opencode/src/cli/cmd/debug/ripgrep.ts)

(searched: cli.md, config.md, commands.md — only `opencode debug config` is mentioned in config.md)

---

## Undocumented Environment Variables

### Runtime Flags

These environment variables exist in the flag system and control runtime behavior but are not listed in any documentation.

| Variable | Type | Description |
| -------- | ---- | ----------- |
| `OPENCODE_LOG_LEVEL` | string | Set log level (DEBUG, INFO, WARN, ERROR) |
| `OPENCODE_PRINT_LOGS` | boolean | Print logs to stderr |
| `OPENCODE_PURE` | boolean | Run without external plugins (mirrors `--pure`) |
| `OPENCODE_DISABLE_PROJECT_CONFIG` | boolean | Disable all project-specific configuration loading |
| `OPENCODE_DISABLE_EXTERNAL_SKILLS` | boolean | Disable loading external skills |
| `OPENCODE_DISABLE_SHARE` | boolean | Disable session sharing entirely |
| `OPENCODE_DISABLE_CHANNEL_DB` | boolean | Disable channel database |
| `OPENCODE_DISABLE_EMBEDDED_WEB_UI` | boolean | Disable embedded web UI in the desktop build |
| `OPENCODE_ALWAYS_NOTIFY_UPDATE` | boolean | Always show update notification even if auto-update is off |
| `OPENCODE_AUTO_HEAP_SNAPSHOT` | boolean | Automatically take heap snapshots on OOM |
| `OPENCODE_SHOW_TTFD` | boolean | Show "time to first data" performance metric |
| `OPENCODE_ENABLE_QUESTION_TOOL` | boolean | Enable the question tool for LLM agent |
| `OPENCODE_DISABLE_FFF` | boolean | Disable FFF (internal flag) |
| `OPENCODE_ENABLE_PARALLEL` | boolean | Enable parallel web search execution |
| `OPENCODE_WEBSEARCH_PROVIDER` | string | Set web search provider |

(source: packages/core/src/flag/flag.ts, packages/opencode/src/effect/runtime-flags.ts, packages/core/src/tool/websearch.ts)

### Logging and Diagnostics

| Variable | Type | Default | Description |
| -------- | ---- | ------- | ----------- |
| `OPENCODE_LOG_LEVEL` | string | — | Log level (DEBUG, INFO, WARN, ERROR) — applies across all packages |
| `OPENCODE_PRINT_LOGS` | boolean | — | Print structured logs to stderr |
| `OPENCODE_DIRECT_TRACE` | boolean | — | Enable direct trace output |
| `OPENCODE_SHOW_TTFD` | boolean | — | Show "time to first data" metric |

(source: packages/core/src/observability/logging.ts:57, packages/opencode/src/index.ts:67-68)

### Network and Auth

| Variable | Type | Default | Description |
| -------- | ---- | ------- | ----------- |
| `OPENCODE_AUTH_CONTENT` | string | — | Inline auth content for credential configuration |
| `OPENCODE_ACP_PROFILE` | string | — | Path to ACP (Agent Client Protocol) profile file |
| `OPENCODE_REPO_CLONE_GITHUB_BASE_URL` | string | — | Base URL for cloning GitHub repos (used in tests and proxy scenarios) |
| `OPENCODE_DB` | string | — | Override path for the SQLite database |

(source: packages/opencode/src/acp/profile.ts:1, packages/core/src/flag/flag.ts:32-33, packages/opencode/src/auth/index.ts:59, packages/core/src/repository.ts:169)

### Desktop and Editor Integration

| Variable | Type | Default | Description |
| -------- | ---- | ------- | ----------- |
| `OPENCODE_CHANNEL` | string | `dev` | Desktop update channel (dev, stable, beta) |
| `OPENCODE_PORT` | number | — | Port for the desktop app's OpenCode server |
| `OPENCODE_EDITOR_SSE_PORT` | number | — | SSE port for editor context communication (used by TUI) |
| `OPENCODE_ZED_DB` | string | — | Path to Zed editor database for editor context |
| `OPENCODE_CALLER` | string | — | Identifies the caller/IDE (e.g., `zed`, `vscode`) |
| `OPENCODE_VERSION` | string | — | Set during build to the current OpenCode version |
| `OPENCODE_PID` | string | — | Set automatically to the process PID at startup |
| `XDG_CONFIG_HOME` | string | — | Base directory for user-specific configuration files |
| `XDG_DATA_HOME` | string | — | Base directory for user-specific data files |
| `SHELL` | string | `bash` | User's preferred shell |

(source: packages/desktop/src/main/index.ts:284, packages/tui/src/context/editor.ts:117, packages/tui/src/editor-zed.ts:189, packages/opencode/src/ide/index.ts:33, packages/core/src/shell.ts:207)

### Cloudflare Provider

| Variable | Description |
| -------- | ----------- |
| `CLOUDFLARE_ACCOUNT_ID` | Cloudflare account ID for AI Gateway |
| `CLOUDFLARE_API_KEY` | Cloudflare API key |
| `CLOUDFLARE_API_TOKEN` | Cloudflare API token |
| `CLOUDFLARE_DEFAULT_ACCOUNT_ID` | Default Cloudflare account ID |
| `CLOUDFLARE_GATEWAY_ID` | Cloudflare AI Gateway ID |

(source: packages/core/src/plugin/provider/cloudflare-ai-gateway.ts, packages/core/src/plugin/provider/cloudflare-workers-ai.ts, packages/opencode/src/plugin/cloudflare.ts)

### Provider Authentication

| Variable | Description |
| -------- | ----------- |
| `ANTHROPIC_API_KEY` | API key for Anthropic provider |
| `OPENAI_API_KEY` | API key for OpenAI provider |
| `GOOGLE_GENERATIVE_AI_API_KEY` | API key for Google Generative AI |
| `AWS_ACCESS_KEY_ID` | AWS access key for Bedrock |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key for Bedrock |
| `AWS_SESSION_TOKEN` | AWS session token for Bedrock |
| `AWS_REGION` | AWS region (default: `us-east-1`) |
| `AWS_PROFILE` | AWS named profile |
| `AWS_BEARER_TOKEN_BEDROCK` | Bearer token for Bedrock |
| `AICORE_SERVICE_KEY` | SAP AI Core service key (JSON) |
| `AICORE_DEPLOYMENT_ID` | SAP AI Core deployment ID |
| `AICORE_RESOURCE_GROUP` | SAP AI Core resource group |
| `EXA_API_KEY` | API key for Exa web search |

These are provider-specific credentials used by plugin providers. They are detected at startup for provider auto-configuration but are not listed in the CLI environment variables documentation.

(source: packages/opencode/src/provider/provider.ts, packages/core/src/plugin/provider/)

### OpenTelemetry Observability

OpenCode supports OpenTelemetry for observability via these environment variables:

| Variable | Description |
| -------- | ----------- |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | OTLP exporter endpoint URL |
| `OTEL_EXPORTER_OTLP_HEADERS` | OTLP exporter headers |
| `OTEL_RESOURCE_ATTRIBUTES` | OTLP resource attributes |

(source: packages/core/src/flag/flag.ts:16-17, packages/core/src/observability/otlp.ts:21)

### Enterprise Storage

| Variable | Default | Description |
| -------- | ------- | ----------- |
| `OPENCODE_STORAGE_ADAPTER` | — | Storage adapter name |
| `OPENCODE_STORAGE_BUCKET` | — | Storage bucket name |
| `OPENCODE_STORAGE_REGION` | `us-east-1` | Storage region |
| `OPENCODE_STORAGE_ACCOUNT_ID` | — | Storage account ID |
| `OPENCODE_STORAGE_ACCESS_KEY_ID` | — | Storage access key ID |
| `OPENCODE_STORAGE_SECRET_ACCESS_KEY` | — | Storage secret access key |
| `OPENCODE_BASE_URL` | — | Base URL for enterprise deployment |

(source: packages/enterprise/src/core/storage.ts)

### Performance Testing

| Variable | Default | Description |
| -------- | ------- | ----------- |
| `OPENCODE_PERFORMANCE` | — | Enable performance test mode |
| `OPENCODE_PERFORMANCE_RUN_ID` | `manual` | Performance benchmark run identifier |
| `OPENCODE_PERFORMANCE_SELECTOR_TRACE` | — | Enable selector tracing in performance tests |
| `OPENCODE_PERFORMANCE_TRACE_DIR` | — | Directory for performance trace output |

(source: packages/app/e2e/performance/)

(searched: cli.md environment variables table and experimental section — none of the above are listed)

---

## Undocumented Experimental Feature Flags

These experimental environment variables exist in the source but are absent from the experimental env vars table in `cli.md`:

| Variable | Type | Description |
| -------- | ---- | ----------- |
| `OPENCODE_EXPERIMENTAL_REFERENCES` | boolean | Enable experimental references feature |
| `OPENCODE_EXPERIMENTAL_WEBSOCKETS` | boolean | Enable experimental websocket support |
| `OPENCODE_EXPERIMENTAL_CODE_MODE` | boolean | Enable experimental code-only mode |

(searched: cli.md experimental section — not found in any)
(source: packages/opencode/src/effect/runtime-flags.ts:42,48,54)

---

## Corrections

### Doc-Listed Experimental Env Var `OPENCODE_EXPERIMENTAL_SCOUT`

Official docs list `OPENCODE_EXPERIMENTAL_SCOUT` in the experimental env vars table (cli.md:727), but the source code discovery did not find this variable in any runtime flag or configuration file. The variable either was renamed or removed from the source. Users referencing this variable should verify it still has an effect in their version.

(source: packages/opencode/src/effect/runtime-flags.ts — searched all 79 lines, no `SCOUT` reference found)

### `networking` Subcommand (Not Discovered)

Official docs document `--cors` flags for the `tui`, `serve`, `web`, and `acp` commands. The `--cors` flag is handled via the `withNetworkOptions()` helper at `packages/opencode/src/cli/network.ts` but was not captured by the CLI flags discovery script because it uses a different pattern than direct `.option()` calls on the command builder. The flag does exist and functions as documented.

(source: packages/opencode/src/cli/network.ts)

### `mcp add` Flags: `--url`, `--env`, `--header`

Official docs (cli.md:232-236) show `opencode mcp add` as an interactive command with no flags. In practice, `opencode mcp add` supports non-interactive flags:

```bash
opencode mcp add --url https://mcp.example.com/sse
opencode mcp add my-local-server --env KEY=VALUE --env OTHER=value
opencode mcp add my-remote --url https://example.com/mcp --header Authorization="Bearer xxx"
```

| Flag | Type | Description |
| ---- | ---- | ----------- |
| `--url` | string | URL for a remote MCP server |
| `--env` | string | Environment variable for a local MCP server (KEY=VALUE, repeatable) |
| `--header` | string | HTTP header for a remote MCP server (KEY=VALUE, repeatable) |

(source: packages/opencode/src/cli/cmd/mcp.ts:438-447)

### `upgrade` Flag: `--method`

Official docs (cli.md:648-652) document the `--method` flag for `opencode upgrade` but describe it as "The installation method that was used; curl, npm, pnpm, bun, brew." In practice, the flag selects which installation method's update mechanism to use, not which method was originally used to install OpenCode. It controls how the upgrade is performed (e.g., which package manager to invoke for the update).

(source: packages/opencode/src/cli/cmd/upgrade.ts:16)

### `attach` Debug Server Options

Official docs for `opencode attach` show only basic auth (`--password`, `--username`) for server connections. In practice, the attach command also supports `--mini`, `--replay`, `--no-replay`, `--replay-limit` — these control the mini interface mode when attached to a remote server. This means remote sessions can also use the compact interface and replay features.

(source: packages/opencode/src/cli/cmd/attach.ts:45-58)
