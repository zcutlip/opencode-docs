# Config V2 Errata

OpenCode Config V2 introduced key name changes from V1 that are not reflected
in the official docs. The official documentation (`config.md`) uses V1-era
singular key names. Users writing fresh V2 configs (not migrated from V1) must
use the plural forms for several top-level keys. Additionally, several V2
sub-object structures differ from V1. This errata documents each discrepancy.

---

## Correction: Plural vs Singular Top-Level Key Names

The official docs show V1 singular key names. Config V2 requires plural names
for the following top-level config keys. V1 configs are automatically detected
and migrated (singular → plural), but fresh V2 configs must use the plural forms
or the fields will be silently ignored.

| Docs / V1 Key | V2 Key | Documentation Location |
|---|---|---|---|
| `command` | `commands` | config.md:559 |
| `snapshot` | `snapshots` | config.md:611 |
| `plugin` | `plugins` | config.md:780 |
| `permission` | `permissions` | config.md:707 |
| `attachment` | `attachments` | config.md:423 |
| `provider` | `providers` | config.md:358 |
| `agent` | `agents` | config.md:500 |

The migration (`v1/config/migrate.ts:45-67`) handles the singular→plural mapping
for all five keys:

```typescript
// migrate.ts (abbreviated)
permissions: permissions(info.permission, info.tools),
snapshots: info.snapshot,
attachments: info.attachment,
commands: info.command,
plugins: info.plugin?.map(...)
```

(sources: packages/core/src/config.ts:59,65,77,92,101;
packages/core/src/v1/config/migrate.ts:45-67;
searched: config.md — `"commands"`, `"snapshots"`, `"plugins"`, `"permissions"`, `"attachments"` not found; only singular forms appear)

---

## Correction: V1-Only Keys Removed in V2

Several top-level keys documented in `config.md` exist only in the V1 schema and
are **not present** in the V2 config. If you write a fresh V2 config, these keys
are silently ignored — V1 detection only kicks in when a config contains
V1-specific keys, and V2-only configs bypass migration entirely.

| V1 Key | V2 Replacement | Documentation Location |
|---|---|---|
| `server` | Not available in config v2 | config.md:289-314 |
| `disabled_providers` | `experimental.policies` (see policies.md) | config.md:811 |
| `enabled_providers` | `experimental.policies` (see policies.md) | config.md:834 |
| `small_model` | Removed — use per-request model selection | config.md:360 |
| `logLevel` | Not available in config v2 | — |
| `autoshare` | `share: "auto"` | — |
| `layout` | Not available in config v2 | — |

### `server` relocated

The `server` block (port, hostname, mdns, cors) was a V1 top-level key. In V2,
these settings are not part of the schema at all. Server configuration is
handled separately through environment variables (`OPENCODE_PORT`,
`OPENCODE_HOST`) and the TUI config (`tui.json`).

### `disabled_providers` / `enabled_providers` replaced by policies

V2 removes the allow/deny provider lists. Use `experimental.policies` instead:

```json
{
  "experimental": {
    "policies": [
      { "effect": "deny", "action": "provider.use", "resource": "openai" }
    ]
  }
}
```

This provides more granular control than the V1 flat lists.

### `small_model` removed

The `small_model` key was a V1 convenience for specifying a cheaper model for
lightweight tasks. In V2, model selection is handled per-agent and per-command,
making a global `small_model` redundant.

### `autoshare` migrated to `share`

V1's `autoshare: true` boolean is migrated to `share: "auto"` during the
V1→V2 migration. Using `autoshare` in a fresh V2 config has no effect.

(v2 schema source: packages/core/src/config.ts:29-107 — none of these keys appear;
V1 detection keys: packages/core/src/v1/config/migrate.ts:10-28 includes all of them;
`logLevel` at line 11, `server` at line 12, `autoshare` at line 17, `disabled_providers` at line 18,
`enabled_providers` at line 19, `small_model` at line 20, `layout` at line 27;
searched: config.md — all shown as available config options)

---

## Correction: Provider Config Structure

The official docs show provider configuration with top-level provider options
(`timeout`, `chunkTimeout`, `setCacheKey`) alongside the model definitions:

```json
{
  "provider": {
    "anthropic": {
      "options": {
        "timeout": 600000,
        "chunkTimeout": 30000,
        "setCacheKey": true
      }
    }
  }
}
```

Config V2 restructures provider configuration significantly. The key is `providers`
(plural), and options live in `request.body` rather than a flat `options` object:

```json
{
  "providers": {
    "anthropic": {
      "api": { "type": "native", "id": "anthropic" },
      "request": {
        "headers": { "X-Custom": "value" },
        "body": { "timeout": 600000 }
      }
    }
  }
}
```

### Key changes:

| V1 / Docs Field | V2 Field | Notes |
|---|---|---|
| `provider` (top-level) | `providers` | Plural top-level key |
| `options.apiKey` | `request.headers` or provider env var | API key moved to headers or env var per provider |
| `options.timeout` | `request.body.timeout` | Wrapped in `request.body` |
| `options.chunkTimeout` | (removed in V2) | Per-chunk timeout no longer a top-level provider option |
| `options.setCacheKey` | (removed in V2) | Cache key behavior consolidated into provider internals |
| `api` (custom provider URL) | `api.url` | Now wrapped in an `api` object with type discriminator |
| `npm` (package name) | `api.package` | Moved into `api.type: "aisdk"` struct |

### Provider-level vs model-level overrides

V1 allowed provider-wide options only. V2 supports per-model overrides through
each model's `request.body`, allowing different settings for different models
from the same provider:

```json
{
  "providers": {
    "anthropic": {
      "models": {
        "claude-sonnet-4-20250514": {
          "request": { "body": { "timeout": 120000 } }
        },
        "claude-haiku-4-20250514": {
          "request": { "body": { "timeout": 60000 } }
        }
      }
    }
  }
}
```

The V1→V2 migration (`migrate.ts:170-190`) handles the conversion, including
lowering V1 provider options through package-specific transforms.

(v2 source: packages/core/src/config.ts:106, packages/core/src/config/provider.ts:7-71;
V1→V2 migration: packages/core/src/v1/config/migrate.ts:170-190;
searched: config.md — lines 366-385 show V1-style `options` with `timeout`/`chunkTimeout`/`setCacheKey`)

---

## Correction: MCP Config Structure (Missing `servers` Wrapper)

The official docs show MCP servers configured as flat keys directly under `mcp`:

```json
{
  "mcp": {
    "jira": { "type": "remote", "url": "https://...", "enabled": false }
  }
}
```

Config V2 wraps server definitions in a `servers` key:

```json
{
  "mcp": {
    "timeout": 30000,
    "servers": {
      "jira": { "type": "remote", "url": "https://...", "disabled": false }
    }
  }
}
```

The `timeout` field (at `mcp` level, not per-server) is also available in V2.
V1's `experimental.mcp_timeout` is migrated into `mcp.timeout`.

Changes per-server:
- V1's `enabled` boolean → V2's `disabled` boolean (inverted logic)
- V1 per-server `timeout` → same, but at server level in V2

(v1 source: packages/core/src/v1/config/mcp.ts:6-63;
v2 source: packages/core/src/config/mcp.ts:6-39;
searched: config.md — flat keys shown at lines 68-90, no `servers` wrapper)

---

## Correction: MCP OAuth Field Names (Snake Case)

V1 MCP OAuth used camelCase:

```json
{
  "oauth": {
    "clientId": "xxx",
    "clientSecret": "xxx",
    "callbackPort": 19876,
    "redirectUri": "https://..."
  }
}
```

Config V2 OAuth uses snake_case:

```json
{
  "oauth": {
    "client_id": "xxx",
    "client_secret": "xxx",
    "callback_port": 19876,
    "redirect_uri": "https://..."
  }
}
```

(v1 source: packages/core/src/v1/config/mcp.ts:26-41;
v2 source: packages/core/src/config/mcp.ts:17-23;
migration mapping: packages/core/src/v1/config/migrate.ts:154-158)

---

## Correction: Compaction Config Key Names

The official docs show compaction using V1-era field names:

```json
{
  "compaction": {
    "auto": true,
    "prune": false,
    "reserved": 10000
  }
}
```

Config V2 uses different field names:

```json
{
  "compaction": {
    "auto": true,
    "prune": false,
    "keep": { "tokens": 4000 },
    "buffer": 10000
  }
}
```

Key mapping:

| V1 / Docs Key | V2 Key | Description |
|---|---|---|
| `reserved` | `buffer` | Token buffer for compaction to avoid overflow |
| `preserve_recent_tokens` | `keep.tokens` | Max tokens from recent turns to preserve verbatim |
| `tail_turns` | *(removed in V2)* | Use `keep.tokens` instead |
| — | `keep` | Object wrapper for preservation settings (V2 only) |

(v1 source: packages/core/src/v1/config/config.ts:146-165;
v2 source: packages/core/src/config/compaction.ts:6-15;
migration: packages/core/src/v1/config/migrate.ts:54-61;
searched: config.md lines 721-736 — shows V1-style `reserved`, no mention of V2 fields)

---

## Correction: Skills Type (Flat Array)

The official config errata (docs/errata/config.md) documents `skills` as an object with
`paths` and `urls` arrays. This describes the V1 schema. Config V2 uses a flat
array of strings — paths and URLs are mixed in one list.

```json
{
  "skills": [
    ".opencode/custom-skills",
    "~/.config/opencode/my-skills",
    "https://example.com/.well-known/skills/"
  ]
}
```

The V1 format is automatically flattened during migration:

```typescript
// migrate.ts:62
skills: info.skills && [...(info.skills.paths ?? []), ...(info.skills.urls ?? [])],
```

(v2 source: packages/core/src/config.ts:89-90; v1 source: packages/core/src/v1/config/config.ts:44;
migration: packages/core/src/v1/config/migrate.ts:62)

---

## Correction: Plugin Config Entry Format

The official docs show plugins as a flat array of npm package name strings. V2
supports objects with per-plugin options in addition to string shorthand.

```json
{
  "plugins": [
    "opencode-helicone-session",
    {
      "package": "@my-org/custom-plugin",
      "options": { "apiKey": "{env:MY_PLUGIN_KEY}" }
    }
  ]
}
```

The `options` field is an arbitrary key-value map passed to the plugin at load
time. This allows configuring plugins per-entry rather than relying on
environment variables.

V1 used tuple syntax `["@my-org/custom-plugin", { ...options }]` which is
automatically migrated to the object format:

```typescript
// migrate.ts:66-68
plugins: info.plugin?.map((plugin) =>
  typeof plugin === "string" ? plugin : { package: plugin[0], options: plugin[1] },
),
```

Strings-only configs work identically in both V1 and V2. The `options` object
format is V2-only and is silently ignored if used in a V1 config.

(v2 source: packages/core/src/config/plugin.ts:5-10;
V1→V2 migration mapping: packages/core/src/v1/config/migrate.ts:66-68;
searched: config.md — only flat string arrays shown at line 780)

---

## Correction: `mode` Key Merged into `agents`

V1 supported both `agent` and `mode` as separate top-level keys for defining
agents. V2 consolidated both into the `agents` key (plural).

The migration merges them, hardcoding `mode: "primary"` for agents defined
under the V1 `mode` key:

```typescript
// migrate.ts:97-104
function agents(info: typeof ConfigV1.Info.Type) {
  const entries = [
    ...Object.entries(info.agent ?? {}),
    ...Object.entries(info.mode ?? {}).map(
      ([name, agent]) => [name, { ...agent, mode: "primary" as const }] as const,
    ),
  ]
  ...
}
```

Using `mode` as a top-level key in a V2-only config has no effect — it is not
a recognized V2 field and won't trigger V1 migration by itself unless other
V1 keys are present.

(V1 detection keys: packages/core/src/v1/config/migrate.ts:21;
V2 schema: packages/core/src/config.ts:29-107 — `mode` not present as top-level key)

---

## Correction: Agent Config Field Names

The official docs (`agents.md`) show agents with V1-era field names:

```json
{
  "agent": {
    "review": {
      "description": "Reviews code",
      "mode": "subagent",
      "model": "anthropic/claude-sonnet-4-5",
      "prompt": "You are a code reviewer.",
      "permission": { "edit": "deny" },
      "temperature": 0.1
    }
  }
}
```

Config V2 uses different field names:

```json
{
  "agents": {
    "review": {
      "description": "Reviews code",
      "mode": "subagent",
      "model": "anthropic/claude-sonnet-4-5",
      "system": "You are a code reviewer.",
      "permissions": [ { "action": "edit", "resource": "*", "effect": "deny" } ],
      "request": { "body": { "temperature": 0.1 } }
    }
  }
}
```

Key mapping:

| V1 / Docs Key | V2 Key | Notes |
|---|---|---|---|
| `agent` (top-level) | `agents` | Plural, like other V2 top-level keys |
| `prompt` | `system` | System prompt string |
| `permission` | `permissions` | Array of rule objects instead of a map |
| `disable` | `disabled` | Boolean |
| `variant` | `variant` | Same key, but V2 also supports per-model variants |
| `temperature` | `request.body.temperature` | Wrapped in `request.body` object |
| `top_p` | `request.body.top_p` | Wrapped in `request.body` object |
| `options` | `request` | Provider-specific settings moved to `request.headers` and `request.body` |

The agent plugin auto-detects legacy agents by checking for V1-only key names.
If any V1 key is present, the agent is decoded using the V1 schema and migrated.
If only V2 key names are used, the V2 schema is applied directly — and V1 names
like `prompt`, `disable`, and `permission` are silently ignored.

(agents.md: lines 147-179, 328-343, 416-550 use V1 field names;
v2 agent source: packages/core/src/config/agent.ts:13-25;
v1 agent source: packages/core/src/v1/config/agent.ts:12-41;
agent detection: packages/core/src/config/plugin/agent.ts:22-34,125-132)

---

## Correction: Top-Level `agents` Key (Plural)

The official docs place custom agent definitions under `agent` (singular):

```json
{ "agent": { "build": { ... }, "plan": { ... } } }
```

Config V2 requires `agents` (plural):

```json
{ "agents": { "build": { ... }, "plan": { ... } } }
```

V1 detection keys include `agent` (singular), so mixed configs that use only
V2 names (`agents` + `permissions`) will not trigger V1 migration. Using
the singular `agent` top-level key in a V2 config will be silently ignored.

(config.md lines 493-515 use `agent` singular; v2 source: packages/core/src/config.ts:62;
V1 detection keys: packages/core/src/v1/config/migrate.ts:10-28)

---

## Undocumented Top-Level Config Option: `tool_output`

Not documented in `config.md`. Controls tool output truncation thresholds.
When either limit is exceeded, the full output is written to a truncation
directory and a preview is returned to the model instead.

```json
{
  "tool_output": {
    "max_lines": 2000,
    "max_bytes": 51200
  }
}
```

- `max_lines` — Maximum lines of tool output before truncation (default: 2000).
- `max_bytes` — Maximum bytes of tool output before truncation (default: 51200, ~50 KB).

These settings affect all tools (`bash`, `read`, `grep`, etc.) and help manage
token usage by preventing oversized outputs from filling the context.

(source: packages/core/src/config.ts:80-82;
packages/core/src/config/tool-output.ts:6-9;
searched: config.md — not found)

---

## Undocumented Top-Level Config Option: `username`

Not documented in `config.md`. Override the display name shown in conversations.

```json
{
  "username": "AI Assistant"
}
```

By default OpenCode uses the system username (`os.userInfo().username`).

(source: packages/core/src/config.ts:56-58;
searched: config.md — not found in config option documentation)

---

## Undocumented Top-Level Config: `enterprise`

Not documented in `config.md`. Enterprise sharing service configuration.

```json
{
  "enterprise": {
    "url": "https://enterprise.example.com"
  }
}
```

Currently supports a single optional `url` field pointing to the enterprise
server.

(source: packages/core/src/config.ts:49-55;
searched: config.md — not found)

---

## Undocumented Top-Level Config: `references` Sub-Options

The `references` key is documented briefly, but the entry types are not.
Each reference entry can be a string (path shorthand) or an object:

```json
{
  "references": {
    "docs": {
      "path": "./docs",
      "description": "Project documentation",
      "hidden": false
    },
    "upstream": {
      "repository": "https://github.com/org/repo.git",
      "branch": "main",
      "description": "Upstream source",
      "hidden": true
    },
    "my-lib": "/path/to/local/lib"
  }
}
```

Reference entry types:

| Field | Type | Description |
|---|---|---|
| `path` (Local) | `string` (required) | Local directory path |
| `repository` (Git) | `string` (required) | Git repository URL |
| `branch` (Git) | `string` (optional) | Git branch (defaults to default branch) |
| `description` | `string` (optional) | Human-readable description |
| `hidden` | `boolean` (optional) | Hide from agent autocomplete |

String shorthand entries are treated as local paths.

(V1 used `reference` singular, aliased to `references` in migration;
source: packages/core/src/config/reference.ts:5-21;
searched: config.md — no detailed entry type documentation)
