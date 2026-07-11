# Config Errata

The official config documentation covers most top-level options, but several
configuration keys and sub-options are missing or under-documented. This errata
documents config features present in the OpenCode source schema
(`packages/core/src/v1/config/config.ts`) and the SDK type definitions
(`packages/sdk/js/src/v2/gen/types.gen.ts`) that have no corresponding entry
in the official docs.

---

## Undocumented Top-level Config Option: `logLevel`

Set the log level directly in your config file. This is only documented as a
CLI flag (`--log-level`), but also works as a config option.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "logLevel": "DEBUG"
}
```

Accepts: `"DEBUG"`, `"INFO"`, `"WARN"`, or `"ERROR"`.

(source: packages/core/src/v1/config/config.ts:37;
searched: config.md, cli.md, troubleshooting.md — found only as CLI flag in cli.md and troubleshooting.md, not as config option)

---

## Undocumented Top-level Config Option: `username`

Override the display name shown in conversations. By default OpenCode uses the
system username (`os.userInfo().username`). Set this to a custom name.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "username": "AI Assistant"
}
```

Useful for distinguishing agents or personalizing multi-user setups.

(source: packages/core/src/v1/config/config.ts:84-86;
searched: config.md, agents.md — not found in any)

---

## Undocumented Top-level Config Option: `skills`

Configure additional skill directories and remote skill sources via the `skills`
option. Skills can be loaded from local paths or fetched from URLs.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "skills": {
    "paths": [".opencode/custom-skills", "~/.config/opencode/my-skills"],
    "urls": ["https://example.com/.well-known/skills/"]
  }
}
```

- `paths` — Array of additional local directories to search for skill files.
- `urls` — Array of URLs to fetch skills from (e.g., a `.well-known/skills/`
  endpoint).

Both fields are optional. Skills loaded this way supplement the standard
`.opencode/skills/` and `~/.config/opencode/skills/` directories.

(source: packages/core/src/v1/config/config.ts:44;
packages/core/src/v1/config/skills.ts:5-12;
searched: config.md, skills.md — not found in any)

---

## Undocumented Top-level Config Option: `enterprise`

Configure enterprise-specific settings. Currently supports a single `url` field
for the enterprise server URL.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "enterprise": {
    "url": "https://enterprise.example.com"
  }
}
```

(source: packages/core/src/v1/config/config.ts:130-132;
searched: config.md — not found)

---

## Undocumented Top-level Config Option: `tool_output`

Control when tool output is truncated and saved to disk. When output exceeds
either the line or byte limit, the full text is written to the truncation
directory and a preview is returned to the model instead.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "tool_output": {
    "max_lines": 2000,
    "max_bytes": 51200
  }
}
```

- `max_lines` — Maximum lines of tool output before truncation (default: 2000).
- `max_bytes` — Maximum bytes of tool output before truncation (default: 51200,
  or 50 KB).

These settings affect all tools (`bash`, `read`, `grep`, etc.) and help manage
token usage by preventing excessively large outputs from filling the context.
(Inference from truncation service being applied generically at the tool
execution layer in `tool.ts:114` and `registry.ts:149`; the schema annotation at
`config.ts:214-215` only says "Thresholds for truncating tool output" without
specifying scope.)

(source: packages/core/src/v1/config/config.ts:133-145;
packages/opencode/src/tool/truncate.ts:16-17,81-82;
searched: config.md — not found in any)

---

## Undocumented Plugin Config: Tuple Syntax

The `plugin` config option accepts more than just a simple string array. The
source schema (`packages/core/src/v1/config/plugin.ts:8`) defines it as a
union of `string | [string, object]`, meaning each entry can be either a
plugin name string or a tuple pairing a name with options.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "plugin": [
    "opencode-helicone-session",
    ["@my-org/custom-plugin", { "version": "2.1.0" }],
    "opencode-wakatime"
  ]
}
```

When a tuple is used, the second element is a `Record<string, unknown>` of
arbitrary options passed to the plugin loading system. The exact options
supported depend on the plugin type — for npm plugins, this can specify a
custom version tag or other npm-specific parameters.

The official docs at plugins.md and config.md only show the simple string
array form.

(source: packages/core/src/v1/config/plugin.ts:5-8;
searched: plugins.md, config.md — only string array form documented)

---

## Undocumented Compaction Sub-options

The `compaction` option in the official docs documents `auto`, `prune`, and
`reserved`, but two additional sub-options exist:

### `compaction.tail_turns`

Number of recent user turns (including their following assistant/tool responses)
to keep verbatim during compaction.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "compaction": {
    "tail_turns": 3
  }
}
```

Default: `2`. Increasing this preserves more context from the most recent
interactions at the cost of fewer compaction savings.

(source: packages/core/src/v1/config/config.ts:154-157;
packages/opencode/src/session/compaction.ts:37,249;
searched: config.md — not found)

### `compaction.preserve_recent_tokens`

Maximum number of tokens from recent turns to preserve verbatim after compaction.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "compaction": {
    "preserve_recent_tokens": 4000
  }
}
```

When set, recent context up to this token budget is kept intact; everything
older is compacted. This works in addition to `tail_turns` to ensure a minimum
amount of recent context survives compaction.

(source: packages/core/src/v1/config/config.ts:158-160;
packages/opencode/src/session/compaction.ts:136;
searched: config.md — not found)

---

## Undocumented Experimental Sub-options

The official docs mention the `experimental` key and document the `policies`
sub-option (config.md:393-408). However, the following additional sub-options
are defined in the config schema without corresponding documentation:

| Key | Type | Description |
|-----|------|-------------|
| `disable_paste_summary` | boolean | Skip the summary after pasting content (inferred from field name — schema lacks explicit annotation) |
| `batch_tool` | boolean | Enable the batch tool for operating on multiple files |
| `openTelemetry` | boolean | Enable OpenTelemetry spans for AI SDK calls (uses `experimental_telemetry` flag) |
| `primary_tools` | string[] | List of tool names that should only be available to primary agents, not subagents |
| `continue_loop_on_deny` | boolean | Continue the agent loop when a tool call is denied instead of stopping |
| `mcp_timeout` | number | Timeout in milliseconds for all MCP server requests |
| `policies` | object[] | Allow/deny rules for OpenCode actions (documented — this is the one documented sub-option) |

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "experimental": {
    "batch_tool": true,
    "primary_tools": ["bash", "write"],
    "continue_loop_on_deny": true,
    "mcp_timeout": 30000
  }
}
```

(source: packages/core/src/v1/config/config.ts:166-186;
searched: config.md — `policies` documented at lines 393-408; all other sub-keys in the table above are not documented)

---

## Undocumented Provider Model Filters: `whitelist` and `blacklist`

Control which models a provider exposes by filtering them by model ID. This is
useful when a provider returns many models and you only want a subset.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "openai": {
      "whitelist": ["gpt-4-turbo", "gpt-3.5-turbo"],
      "blacklist": ["gpt-4-realtime-preview"]
    }
  }
}
```

- `whitelist` — Only models with these exact IDs are shown (allowlist).
- `blacklist` — Models with these exact IDs are hidden (denylist).

Each entry must be the complete model ID — matching is done by exact string
comparison (`Array.includes()`), not by glob or pattern matching. An entry of
`"gpt-4*"` would match only a model whose literal ID is `"gpt-4*"`, not
`"gpt-4-turbo"`. When both are set, `blacklist` takes precedence (models in
the blacklist are excluded even if they match the whitelist).

(source: packages/opencode/src/provider/provider.ts:1349-1350;
searched: config.md, providers.md — not found in any)

---

## Undocumented Provider Option: `enterpriseUrl`

For providers using copilot-style authentication, set the GitHub Enterprise URL
via the `enterpriseUrl` option in the provider's `options` block.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "github-copilot": {
      "options": {
        "enterpriseUrl": "https://github.mycompany.com"
      }
    }
  }
}
```

This is distinct from `baseURL` — it configures the GitHub Enterprise
authentication endpoint, not the model API endpoint.

(source: packages/opencode/src/config/provider.ts:84-86;
searched: config.md, providers.md — not found in any)

---

## Undocumented Agent Config Option: `variant`

Select a model variant for an agent via the `variant` field in the agent
configuration. While model variants are documented as a provider-level concept
(`provider.<name>.models.<model>.variants`), the per-agent `variant` field
lets you pick which variant of the agent's configured model to use.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "agent": {
    "deep-thinker": {
      "description": "Uses high reasoning effort",
      "model": "openai/gpt-5",
      "variant": "high"
    },
    "quick-responder": {
      "description": "Uses minimal reasoning",
      "model": "openai/gpt-5",
      "variant": "minimal"
    }
  }
}
```

If not set, the model's default variant is used. This is distinct from the
`--variant` CLI flag and the `variant_cycle` keybind — those operate at the
session level, whereas this sets a fixed default for an agent.

(searched: config.md, agents.md — not found in any;
source: packages/sdk/js/src/v2/gen/types.gen.ts:1234)

---

## Undocumented Command Config Option: `variant`

Custom commands also support the `variant` field, the same way agents do. The
command Info schema (packages/core/src/v1/config/command.ts:10) defines
`variant` as an optional string alongside `template`, `agent`, `model`, and
`subtask`.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "command": {
    "analyze": {
      "template": "Analyze the codebase and suggest improvements.",
      "agent": "plan",
      "variant": "high"
    }
  }
}
```

When set, the named variant for the command's model (or the default model if
not overridden) is used. This is independent of the `--variant` CLI flag and
the `variant_cycle` keybind.

The official docs for commands.md document `template`, `description`, `agent`,
`model`, and `subtask` but omit `variant`.

(source: packages/core/src/v1/config/command.ts:10;
searched: commands.md — not found in any)

## Undocumented MCP OAuth Config Option: `redirectUri`

When configuring OAuth for a remote MCP server, you can override the default
redirect URI using the `redirectUri` field inside the `oauth` block.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "my-oauth-server": {
      "type": "remote",
      "url": "https://mcp.example.com/mcp",
      "oauth": {
        "clientId": "{env:MY_MCP_CLIENT_ID}",
        "clientSecret": "{env:MY_MCP_CLIENT_SECRET}",
        "redirectUri": "https://my-app.example.com/oauth/callback"
      }
    }
  }
}
```

Defaults to `http://127.0.0.1:19876/mcp/oauth/callback`. Set this when you
need to use a custom callback endpoint (e.g., when integrating with a web
application that handles the OAuth exchange server-side).

The official docs document `clientId`, `clientSecret`, and `scope` for the
`oauth` block but omit `redirectUri`.

(searched: mcp-servers.md — clientId, clientSecret, scope listed but
redirectUri missing;
source: packages/sdk/js/src/v2/gen/types.gen.ts:1431)

---

## Undocumented Provider Config Fields: `api`, `env`, `id`

The provider Info schema defines `api`, `env`, and `id` as top-level provider
config fields alongside the documented `name` and `npm`. These control how
OpenCode connects to and authenticates with the provider.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "my-custom-provider": {
      "api": "https://api.myprovider.com",
      "name": "My Provider",
      "id": "my-custom-provider",
      "env": ["MY_PROVIDER_API_KEY", "MY_PROVIDER_TOKEN"],
      "npm": "@ai-sdk/openai-compatible",
      "options": {
        "baseURL": "https://api.myprovider.com/v1/chat/completions"
      }
    }
  }
}
```

- `api` — Override the API base URL for the provider's SDK package. Distinct
  from `options.baseURL` which sets the chat completions endpoint.
- `env` — Array of environment variable names that OpenCode checks for
  credentials when auto-detecting this provider. If any are set, the provider
  is auto-configured.
- `id` — Explicit provider identifier, matching the key used in the credential
  store (`auth.json`). If omitted, the provider key in the config is used.

The official docs document `name`, `npm`, `models`, and `options.*` but do not
mention `api`, `env`, or `id`.

(source: packages/core/src/v1/config/provider.ts:77-80;
searched: config.md, providers.md — not found in any)

---

## Correction: Compaction `reserved` Default

The official docs state the `compaction.reserved` option is a "Token buffer for
compaction. Leaves enough window to avoid overflow during compaction," but do
not specify the default value. The default is effectively managed by the runtime
and does not have a hard-coded constant in the config schema — it is used as an
optional override parameter rather than having a numeric default. When unset,
the runtime uses an internal heuristic that varies based on model context
limits.

(source: packages/core/src/v1/config/config.ts:161-163)
