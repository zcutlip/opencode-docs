# Config Errata

The official config documentation covers most top-level options, but several
configuration keys and sub-options are missing or under-documented. This errata
documents config features present in the OpenCode source schema
(`packages/opencode/src/config/config.ts`) that have no corresponding entry in
the official docs.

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

(source: packages/opencode/src/config/config.ts:103;
searched: config.md, cli.md — only documented as CLI flag, not config option)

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

(source: packages/opencode/src/config/config.ts:149-151;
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

(source: packages/opencode/src/config/config.ts:110;
packages/opencode/src/config/skills.ts:1-16;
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

(source: packages/opencode/src/config/config.ts:199-203;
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

(source: packages/opencode/src/config/config.ts:204-216;
packages/opencode/src/tool/truncate.ts:16-17,81-82;
searched: config.md — not found in any)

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

(source: packages/opencode/src/config/config.ts:225-228;
packages/opencode/src/session/compaction.ts:37,249)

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

(source: packages/opencode/src/config/config.ts:229-231;
packages/opencode/src/session/compaction.ts:136;
searched: config.md — not found)

---

## Undocumented Experimental Sub-options

The official docs mention the `experimental` key exists but list none of its
sub-options. The following fields are defined in the config schema:

| Key | Type | Description |
|-----|------|-------------|
| `disable_paste_summary` | boolean | Skip the summary after pasting content |
| `batch_tool` | boolean | Enable the batch tool for operating on multiple files |
| `openTelemetry` | boolean | Enable OpenTelemetry spans for AI SDK calls (uses `experimental_telemetry` flag) |
| `primary_tools` | string[] | List of tool names that should only be available to primary agents, not subagents |
| `continue_loop_on_deny` | boolean | Continue the agent loop when a tool call is denied instead of stopping |
| `mcp_timeout` | number | Timeout in milliseconds for all MCP server requests |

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

(source: packages/opencode/src/config/config.ts:237-254;
searched: config.md — only `"experimental": {}` placeholder documented, no sub-keys)

---

## Undocumented Provider Model Filters: `whitelist` and `blacklist`

Control which models a provider exposes by filtering them by model ID. This is
useful when a provider returns many models and you only want a subset.

```json title="opencode.json"
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "openai": {
      "whitelist": ["gpt-4*", "gpt-3.5*"],
      "blacklist": ["gpt-4-realtime*"]
    }
  }
}
```

- `whitelist` — Only models matching these patterns are shown (allowlist).
- `blacklist` — Models matching these patterns are hidden (denylist).

Patterns use glob-style matching. When both are set, `blacklist` takes
precedence (models matching the blacklist are excluded even if they match the
whitelist).

(source: packages/opencode/src/config/provider.ts:77-78;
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

## Correction: Compaction `reserved` Default

The official docs state the `compaction.reserved` option is a "Token buffer for
compaction. Leaves enough window to avoid overflow during compaction," but do
not specify the default value. The default is effectively managed by the runtime
and does not have a hard-coded constant in the config schema — it is used as an
optional override parameter rather than having a numeric default. When unset,
the runtime uses an internal heuristic that varies based on model context
limits.

(source: packages/opencode/src/config/config.ts:232-234)
