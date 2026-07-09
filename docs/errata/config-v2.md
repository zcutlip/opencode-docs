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
|---|---|---|
| `command` | `commands` | config.md:559 |
| `snapshot` | `snapshots` | config.md:611 |
| `plugin` | `plugins` | config.md:780 |
| `permission` | `permissions` | config.md:707 |
| `attachment` | `attachments` | config.md:423 |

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
|---|---|---|
| `agent` (top-level) | `agents` | Plural, like other V2 top-level keys |
| `prompt` | `system` | System prompt string |
| `permission` | `permissions` | Array of rule objects instead of a map |
| `disable` | `disabled` | Boolean |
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
