# CLI Errata

Analysis of the OpenCode CLI against official docs (`cli.md`, `config.md`, `commands.md`) uncovers undocumented global flags, subcommand flags, several undocumented CLI commands, and environment variables present in the source but missing from the documentation. Source locations are drawn from `/tmp/opencode-discovery/cli-flags.json` and `/tmp/opencode-discovery/env-vars.json`.

---

## Undocumented Global Flag: `--pure`

Run without loading external plugins. Only built-in plugins and explicitly configured plugins are loaded.

```bash
opencode --pure
```

This flag disables the plugin loader from scanning for external plugins in `~/.config/opencode/plugins/` and `.opencode/plugins/`. Useful for debugging plugin-related issues or ensuring a clean environment without configuration pollution.

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/temporary.ts:28)

---

## Undocumented CLI Command: `opencode plugin`

Install npm plugins and update configuration. The primary command is `opencode plugin` with `opencode plug` as an alias. This is completely absent from the documentation.

```bash
opencode plugin <module>           # Install a plugin from npm
opencode plugin --global <module>  # Install in global config
opencode plugin --force <module>   # Replace existing version
```

### Positional Arguments

| Argument   | Type   | Description            |
| ---------- | ------ | ---------------------- |
| `<module>` | string | npm module name to install |

### Flags

| Flag       | Type    | Default | Description                          |
| ---------- | ------- | ------- | ------------------------------------ |
| `--global` | boolean | false   | Install in global config             |
| `--force`  | boolean | false   | Replace existing plugin version      |

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/cli/cmd/plug.ts:178-198)

---

## Undocumented CLI Command: `opencode db`

Database introspection and migration tools. Opens an interactive `sqlite3` shell or runs a query against the OpenCode internal database. Completely absent from the documentation.

```bash
opencode db query "SELECT COUNT(*) FROM sessions"  # Run query with tsv output (default)
opencode db query "SELECT * FROM messages LIMIT 5" --format json
opencode db path                                     # Print database file path
opencode db migrate                                  # Migrate JSON data to SQLite
```

### Subcommands

| Subcommand  | Description                                              |
| ----------- | -------------------------------------------------------- |
| `query`     | Run a SQL query; defaults to TSV table output, `--format json` for JSON |
| `path`      | Print the database file path                             |
| `migrate`   | Migrate JSON data to SQLite (merges with existing data)  |

### `query` Flags

| Flag       | Type   | Choices     | Default | Description   |
| ---------- | ------ | ----------- | ------- | ------------- |
| `--format` | string | `json`, `tsv` | `tsv`  | Output format |

The database file path is printed by `opencode db path` and lives at `Global.Path.data/opencode.db`.

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/cli/cmd/db.ts:12-120)

---

## Undocumented CLI Command: `opencode pr`

Fetch and checkout a GitHub PR branch, then run OpenCode in that context. Requires the `gh` CLI to be installed and authenticated. Completely absent from the documentation.

```bash
opencode pr 42    # Fetches PR #42, checks out pr/42, then starts opencode
```

### Positional Arguments

| Argument   | Type   | Description            |
| ---------- | ------ | ---------------------- |
| `<number>` | number | PR number to checkout (required) |

The command:
1. Uses `gh pr checkout <number> --branch pr/<number> --force` to check out the PR
2. Detects cross-repository (fork) PRs and adds the fork as a remote
3. Parses PR body for session links and switches to the linked session

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/cli/cmd/pr.ts:8-138)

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

| Subcommand  | Description                                              |
| ----------- | -------------------------------------------------------- |
| `login`     | Log in to a console server at `<url>`                    |
| `logout`    | Log out; optionally specify account email                |
| `switch`    | Switch active organization                               |
| `orgs`      | List organizations for all linked accounts               |
| `open`      | Open active console account in the browser               |

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/cli/cmd/account.ts:175-258)

---

## Undocumented CLI Command: `opencode completion`

Generate shell completion scripts for bash, zsh, and fish. Built-in yargs feature wired up in the CLI but not mentioned in documentation.

```bash
opencode completion              # Print completion script
```

Pipe the output to your shell's completion directory or source it directly. For example, for zsh:

```bash
opencode completion > /usr/local/share/zsh/site-functions/_opencode
```

(searched: cli.md, config.md, commands.md — not found in any)
(source: packages/opencode/src/index.ts:156)

---

## Undocumented `run` Flags

The `opencode run` command has four flags present in the source that are missing from the CLI documentation flag table.

### `--password`

Basic auth password for the remote server. Defaults to `OPENCODE_SERVER_PASSWORD` environment variable.

```bash
opencode run --attach http://localhost:4096 --password mysecret "Explain closures"
```

(source: packages/opencode/src/cli/cmd/run.ts:275)

### `--dir`

Directory to run in; path on the remote server if attaching to a running instance.

```bash
opencode run --dir /path/to/project "Build the project"
```

(source: packages/opencode/src/cli/cmd/run.ts:280)

### `--variant`

Model variant string, provider-specific reasoning effort (e.g., `high`, `max`, `minimal`). Passed to the model provider to control reasoning depth or behavior.

```bash
opencode run --model openai/gpt-5 --variant high "Complex reasoning task"
```

(source: packages/opencode/src/cli/cmd/run.ts:288)

### `--thinking`

Show thinking/reasoning blocks in the output. When set, the model's internal reasoning steps are displayed alongside the final response.

```bash
opencode run --thinking "Explain your reasoning step by step"
```

(source: packages/opencode/src/cli/cmd/run.ts:292)

(searched: cli.md — run flag table does not list any of these four flags)
(source: packages/opencode/src/cli/cmd/run.ts:275–297)

---

## Undocumented `attach` Flags

The `opencode attach` command is missing three flags from its documented flag table.

### `--continue`

Continue the last session when attaching.

```bash
opencode attach http://localhost:4096 --continue
```

(source: packages/opencode/src/cli/cmd/tui/attach.ts:23)

### `--fork`

Fork the session when continuing. Requires `--continue` or `--session`.

```bash
opencode attach http://localhost:4096 --continue --fork
```

(source: packages/opencode/src/cli/cmd/tui/attach.ts:33)

### `--password`

Basic auth password (defaults to `OPENCODE_SERVER_PASSWORD`).

```bash
opencode attach http://localhost:4096 --password mysecret
```

(source: packages/opencode/src/cli/cmd/tui/attach.ts:37)

(searched: cli.md — attach flag table does not list any of these three flags)
(source: packages/opencode/src/cli/cmd/tui/attach.ts:23–37)

---

## Undocumented `export` Flag: `--sanitize`

Redact sensitive transcript and file data from the exported JSON output.

```bash
opencode export <sessionID> --sanitize
```

Useful when sharing exported session data publicly or with third parties.

(searched: cli.md — export section mentions no flags)
(source: packages/opencode/src/cli/cmd/export.ts:232)

---

## Undocumented `auth login` Flags

The `opencode auth login` command supports two non-interactive flags for automation and scripting.

### `--provider`

Provider ID or name to log in to. Skips the provider selection prompt.

```bash
opencode auth login --provider anthropic
```

(source: packages/opencode/src/cli/cmd/providers.ts:282)

### `--method`

Login method label. Skips the method selection prompt (e.g., when a provider supports multiple authentication methods).

```bash
opencode auth login --provider openai --method api-key
```

(source: packages/opencode/src/cli/cmd/providers.ts:287)

(searched: cli.md — auth login section mentions no flags)
(source: packages/opencode/src/cli/cmd/providers.ts:282–287)

---

## Undocumented `agent create` Flags

Official docs show `opencode agent create` as an interactive command with no flags, but the source defines several flags for non-interactive use. These allow scripting agent creation.

| Flag          | Type   | Description                                    |
| ------------- | ------ | ---------------------------------------------- |
| `--path`      | string | Directory path to generate the agent file      |
| `--description` | string | What the agent should do                     |
| `--mode`      | string | Agent mode (primary, subagent, all)            |
| `--tools`     | string | Tool configuration string                      |
| `--model`     | string | Model to use in the format provider/model      |

```bash
opencode agent create --path .opencode/agents/ --description "Code reviewer" --mode subagent
```

(searched: cli.md — agent create section shows only interactive usage, no flags)
(source: packages/opencode/src/cli/cmd/agent.ts:25–42)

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

(source: packages/opencode/src/cli/cmd/debug/agent.ts:27)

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

(source: packages/opencode/src/cli/cmd/debug/ripgrep.ts:38-48)

(searched: cli.md, config.md, commands.md — only `opencode debug config` is mentioned in config.md:242)
(source: packages/opencode/src/cli/cmd/debug/agent.ts, packages/opencode/src/cli/cmd/debug/ripgrep.ts)

---

## Missing `--mdns` Flag in `tui` Table

The default TUI command (`opencode [project]`) section in `cli.md` lists only `--port` and `--hostname` but omits `--mdns`. The source adds all network options via `withNetworkOptions(yargs)` which includes `--mdns` and `--mdns-domain` (and `--cors`), not just `--port` and `--hostname`.

| Flag     | Type    | Default | Description                                                 |
| -------- | ------- | ------- | ----------------------------------------------------------- |
| `--mdns` | boolean | false   | Enable mDNS service discovery (defaults hostname to 0.0.0.0) |

```bash
opencode --mdns
```

This flag is correctly documented for `opencode serve` and `opencode web` but missing from the TUI table.

(source: packages/opencode/src/cli/network.ts:16-19)

---

## Missing `--mdns-domain` Flag in `serve` and `web` Tables

Official docs in `cli.md` list `--port`, `--hostname`, `--mdns`, and `--cors` for both `opencode serve` and `opencode web` commands, but omit `--mdns-domain`.

The flag IS documented on the dedicated [server.md](/docs/server) and [web.md](/docs/web) pages:

```bash
opencode serve --mdns --mdns-domain myproject.local
opencode web --mdns --mdns-domain myproject.local
```

Default value is `opencode.local`. The cli.md flag tables should be updated to include this flag for parity with the dedicated command pages.

(source: packages/opencode/src/cli/network.ts:21-25, documented in server.md & web.md)

---

## Undocumented Environment Variables

### Feature Flags

These boolean environment variables exist in `packages/opencode/src/flag/flag.ts` to control runtime behavior but are not listed in any documentation.

| Variable                              | Location                          | Description                                            |
| ------------------------------------- | --------------------------------- | ------------------------------------------------------ |
| `OPENCODE_ALWAYS_NOTIFY_UPDATE`       | `flag/flag.ts:36`                 | Always show update notification, even if auto-update is off |
| `OPENCODE_AUTO_HEAP_SNAPSHOT`         | `flag/flag.ts:31`                 | Automatically take heap snapshots                      |
| `OPENCODE_DISABLE_CHANNEL_DB`         | `flag/flag.ts:79`                 | Disable channel database                               |
| `OPENCODE_DISABLE_EMBEDDED_WEB_UI`    | `flag/flag.ts:77`                 | Disable embedded web UI in the desktop build            |
| `OPENCODE_DISABLE_EXTERNAL_SKILLS`    | `flag/flag.ts:50`                 | Disable loading external skills                         |
| `OPENCODE_DISABLE_PROJECT_CONFIG`     | `flag/flag.ts:90`                 | Disable project-specific configuration                  |
| `OPENCODE_ENABLE_QUESTION_TOOL`       | `flag/flag.ts:54`                 | Enable the question tool for LLM agent                  |
| `OPENCODE_PURE`                       | `flag/flag.ts:99`, `index.ts:92`  | Run in pure mode without project config (mirrors `--pure`) |
| `OPENCODE_SHOW_TTFD`                  | `flag/flag.ts:39`                 | Show "time to first data" metric                       |
| `OPENCODE_SKIP_MIGRATIONS`            | `flag/flag.ts:80`                 | Skip data migration on startup                         |
| `OPENCODE_STRICT_CONFIG_DEPS`         | `flag/flag.ts:81`                 | Enable strict config dependency validation             |

### Undocumented Experimental Feature Flags

Two experimental environment variables exist in the source but are absent from the experimental env vars table in `cli.md`:

| Variable                              | Location                          | Description                                            |
| ------------------------------------- | --------------------------------- | ------------------------------------------------------ |
| `OPENCODE_EXPERIMENTAL_HTTPAPI`       | `flag/flag.ts:84`                 | Enable experimental HTTP API                           |
| `OPENCODE_EXPERIMENTAL_WORKSPACES`    | `flag/flag.ts:85`                 | Enable experimental workspaces                         |

### Network and Auth Environment Variables

| Variable                    | Type    | Default     | Description                                          |
| --------------------------- | ------- | ----------- | ---------------------------------------------------- |
| `HTTP_PROXY`                | string  | —           | HTTP proxy URL for outgoing requests                 |
| `HTTPS_PROXY`               | string  | —           | HTTPS proxy URL for outgoing secure requests         |
| `OPENCODE_AUTH_CONTENT`     | string  | —           | Inline auth content for credential configuration     |
| `OPENCODE_EDITOR_SSE_PORT`  | string  | —           | Port for editor SSE communication                    |
| `OPENCODE_PID`              | string  | —           | Set automatically to the process PID at startup      |

### Provider-Specific Environment Variables

| Variable                              | Location                          | Description                                            |
| ------------------------------------- | --------------------------------- | ------------------------------------------------------ |
| `AICORE_DEPLOYMENT_ID`                | `provider/provider.ts:510`        | SAP AI Core deployment ID                              |
| `AICORE_RESOURCE_GROUP`               | `provider/provider.ts:511`        | SAP AI Core resource group                             |
| `AICORE_SERVICE_KEY`                  | `provider/provider.ts:502`        | SAP AI Core service key (JSON)                         |
| `ANTHROPIC_API_KEY`                   | test files                        | API key for Anthropic provider                         |
| `AWS_BEARER_TOKEN_BEDROCK`            | `provider/provider.ts:263`        | Bearer token for AWS Bedrock                           |
| `AWS_CONTAINER_CREDENTIALS_FULL_URI`  | `provider/provider.ts:275`        | AWS ECS container credentials URI for Bedrock          |
| `AWS_CONTAINER_CREDENTIALS_RELATIVE_URI` | `provider/provider.ts:275`     | AWS ECS container credentials relative URI for Bedrock |
| `EXA_API_KEY`                         | `tool/mcp-exa.ts:4`               | API key for Exa web search                             |

### Plugin and Cloudflare Environment Variables

| Variable                     | Location                          | Description                                      |
| ---------------------------- | --------------------------------- | ------------------------------------------------ |
| `CLOUDFLARE_ACCOUNT_ID`      | `plugin/cloudflare.ts:31`         | Cloudflare account ID for AI gateway             |
| `CLOUDFLARE_API_TOKEN`       | `infra/console.ts:245`            | Cloudflare API token                             |
| `CLOUDFLARE_DEFAULT_ACCOUNT_ID` | `infra/console.ts:244`         | Default Cloudflare account ID                    |
| `CLOUDFLARE_GATEWAY_ID`      | `plugin/cloudflare.ts:41`         | Cloudflare AI gateway ID                         |
| `OPENCODE_PLUGIN_META_FILE`  | `plugin/install.ts`, tests        | Path to plugin metadata JSON file                |

### Desktop Environment Variables

| Variable                  | Location                          | Default   | Description                                      |
| ------------------------- | --------------------------------- | --------- | ------------------------------------------------ |
| `OPENCODE_CHANNEL`        | `desktop-electron` config         | `dev`     | Desktop update channel (dev, stable, beta)       |
| `OPENCODE_PORT`           | `desktop-electron/src/main/index.ts:296` | —    | Port for the desktop app's OpenCode server        |

### Observability Environment Variables

OpenCode supports OpenTelemetry for observability:

| Variable                        | Location                          | Description                                      |
| ------------------------------- | --------------------------------- | ------------------------------------------------ |
| `OTEL_EXPORTER_OTLP_ENDPOINT`   | `control-plane/workspace.ts:120`  | OpenTelemetry OTLP exporter endpoint             |
| `OTEL_EXPORTER_OTLP_HEADERS`    | `control-plane/workspace.ts:119`  | OpenTelemetry OTLP exporter headers              |
| `OTEL_RESOURCE_ATTRIBUTES`      | `control-plane/workspace.ts:121`  | OpenTelemetry resource attributes                |

### Enterprise Storage Environment Variables

| Variable                             | Location                   | Default     | Description                               |
| ------------------------------------ | -------------------------- | ----------- | ----------------------------------------- |
| `OPENCODE_STORAGE_ACCESS_KEY_ID`     | `enterprise/.../storage.ts:71` | —        | Storage access key ID                     |
| `OPENCODE_STORAGE_ACCOUNT_ID`        | `enterprise/.../storage.ts:78` | —        | Storage account ID                        |
| `OPENCODE_STORAGE_ADAPTER`           | `enterprise/.../storage.ts:87` | —        | Storage adapter name                      |
| `OPENCODE_STORAGE_BUCKET`            | `enterprise/.../storage.ts:67` | —        | Storage bucket name                       |
| `OPENCODE_STORAGE_REGION`            | `enterprise/.../storage.ts:68` | `us-east-1` | Storage region                          |
| `OPENCODE_BASE_URL`                  | `enterprise/vite.config.ts:26` | —         | Base URL for enterprise deployment            |

(searched: cli.md environment variables table and experimental section — none of the above are listed)
(source: packages/opencode/src/flag/flag.ts, packages/opencode/src/util/network.ts, packages/opencode/src/provider/provider.ts, packages/opencode/src/tool/mcp-exa.ts, packages/opencode/src/auth/index.ts, packages/opencode/src/plugin/cloudflare.ts, packages/enterprise/src/core/storage.ts)

---

## Corrections

### Doc-Listed Experimental Env Vars in Source (Discovery Miss)

The `cli.md` experimental env vars table lists four variables that were missed by the source code discovery tool but **do exist** in the source code at `flag.ts`:

- `OPENCODE_EXPERIMENTAL_BASH_DEFAULT_TIMEOUT_MS` (`flag.ts:68`, uses `number()` helper)
- `OPENCODE_EXPERIMENTAL_OUTPUT_TOKEN_MAX` (`flag.ts:69`, uses `number()` helper)
- `OPENCODE_EXPERIMENTAL_FILEWATCHER` (`flag.ts:58`, uses `Config.boolean()`)
- `OPENCODE_EXPERIMENTAL_MARKDOWN` (`flag.ts:74`, uses `!falsy()` helper)

The discovery tool (`env-vars.json`) missed these because they use non-standard access patterns (`number()`, `Config.boolean()`, `!falsy()`) instead of the typical `truthy()` pattern. These are real runtime environment variable checks, not config schema options.

Additionally, `OPENCODE_EXPERIMENTAL_DISABLE_FILEWATCHER` also exists at `flag.ts:61` — both the enable and disable variants are present in source.

(source: flag.ts:58-74)

### `attach` Command Description: Missing Continue/Session Context

Official docs state the `attach` command lets you "Attach a terminal to an already running OpenCode backend server started via `serve` or `web` commands" and show only `--dir` and `--session` flags. In practice, `attach` also supports `--continue` (to resume the last session), `--fork` (to branch a continued session), and `--password` (for authenticated servers). This means the documented workflow omits common use cases like re-attaching to an ongoing session.

(source: packages/opencode/src/cli/cmd/tui/attach.ts:23–37, cli.md:74–79)
