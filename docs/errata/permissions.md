# Permissions Errata

This document covers permission features not described in the official
permissions documentation, corrects inaccuracies, and explains important
behavioral details that affect how permissions work at runtime.

---

## Undocumented Permission Key: `todowrite`

The `todowrite` permission controls whether agents can modify the session todo
list via the `todowrite` tool. It appears in the config schema as an
`Action`-only key (no per-pattern granularity, unlike `read` or `bash`):

```json title="opencode.json"
{
  "permission": {
    "todowrite": "deny"
  }
}
```

By default, the `general` subagent denies `todowrite`, preventing it from
modifying the todo list while other agents (build, plan) allow it. When a parent
agent launches a subagent that has `todowrite` denied, the child session
explicitly blocks the tool so the subagent cannot write todos.

It is **not listed** in the "Available Permissions" section of `permissions.md`,
even though it is a first-class permission key in the config schema.

(source: packages/core/src/v1/config/permission.ts:27,
packages/opencode/src/tool/todo.ts:26-39,
packages/opencode/src/agent/agent.ts:153)
(searched: permissions.md - not found in any)

---

## Undocumented Permission Type: `list`

The `list` permission key is defined in the config schema as a `Rule`-typed key
(supporting per-pattern granular rules), and is used by the built-in `explore`
subagent — presumably for file/directory listing operations (purpose inferred
from key name — no source comment or discovery JSON entry confirms):

```json title="(semantic equivalent)"
{
  "permission": {
    "list": "allow"
  }
}
```

The `explore` agent explicitly whitelists `list`, alongside `grep` and `glob`,
while denying all other tools by default. Despite being a known permission key
in the schema and actively used by built-in agents, it does **not** appear in
the "Available Permissions" table in `permissions.md`.

(source: packages/core/src/v1/config/permission.ts:23,
packages/opencode/src/agent/agent.ts:169)
(searched: permissions.md - not found in any)

---

## Undocumented Permission Keys: `plan_enter` / `plan_exit`

OpenCode has two internal permission keys that control plan mode transitions:

- **`plan_enter`** — governs whether an agent can suggest switching to the plan
  agent via the plan_enter tool
- **`plan_exit`** — governs whether the plan agent can finalize and exit plan
  mode via the `plan_exit` tool

By default, both are **denied**. The build agent explicitly overrides
`plan_enter` to `"allow"`, enabling it to suggest planning. The plan agent
overrides `plan_exit` to `"allow"`, enabling it to exit plan mode and hand off
to the build agent. When running via `opencode run` (non-interactive mode),
both are explicitly set to `"deny"` since plan transitions are not applicable.

```json title="opencode.json"
{
  "permission": {
    "plan_enter": "allow",
    "plan_exit": "allow"
  }
}
```

These keys are **not documented** in `permissions.md`, and their default values
vary per agent, which makes it difficult to understand why plan mode transitions
may fail in custom agent configurations.

(source: packages/opencode/src/agent/agent.ts:95-96,116-117,132,
packages/opencode/src/cli/cmd/run.ts:361-369,
packages/opencode/src/tool/plan-enter.txt)
(searched: permissions.md, agents.md - not found in any)

---

## Undocumented Behavior: Precedence via `findLast()` + Ruleset Merge Order

Permission rules are evaluated using `findLast()` — the last matching rule in
the merged flat ruleset wins. The ruleset is built by concatenating layers in
order: defaults → user config → agent overrides → session rules. Since
`findLast()` finds the last match, later layers take precedence.

The `fromConfig()` function does **not** sort or reorder keys — it preserves
`Object.entries()` iteration order, which follows ES6 insertion order. The
schema parser uses `propertyOrder: "original"` so that user key order is
preserved.

```typescript
// fromConfig() — no sorting, preserves insertion order
export function fromConfig(permission: ConfigPermissionV1.Info) {
  const ruleset: PermissionV1.Rule[] = []
  for (const [key, value] of Object.entries(permission)) {
    if (typeof value === "string") {
      ruleset.push({ permission: key, action: value, pattern: "*" })
      continue
    }
    ruleset.push(
      ...Object.entries(value).map(([pattern, action]) => ({ permission: key, pattern: expand(pattern), action })),
    )
  }
  return ruleset
}
```

Combined with `merge()` (which simply flattens rulesets together) and
`findLast()` evaluation, this means:

- Within a single layer (e.g., user global config), the **last key wins** when
  multiple keys match the same tool (e.g., placing `"*"` after `"bash"` means
  `"*"` overrides `"bash"`).
- Between layers: session > agent > user global > defaults.
- Sub-pattern order inside object syntax (e.g., within `bash: { ... }`) is also
  preserved, and `findLast` applies there too.

This makes the documented "last matching rule wins" description correct, but
the mechanics of how rules are merged and sorted are not described in the docs.

(source: packages/opencode/src/permission/index.ts:33,
packages/opencode/src/permission/index.ts:187-199,
packages/core/src/v1/config/permission.ts:15-16)
(searched: permissions.md, cli.md, config.md — not found in any)

---

## Undocumented Behavior: Tool Disable Detection

The `disabled()` function determines whether a tool should be hidden from the UI
by checking if the last matching rule has both `pattern: "*"` and `action:
"deny"`. This is a stricter check than a mere "denied" permission — a tool is
only "disabled" (hidden) if it is denied globally, not denied for specific
patterns.

The function also internally normalizes `write` and `apply_patch` to the `edit`
permission, and normalizes `list_mcp_resources`, `list_mcp_resource_templates`,
and `read_mcp_resource` to the `read` permission, so denying `edit` or `read`
with a wildcard pattern hides their respective aliases:

```typescript
const edits = ["edit", "write", "apply_patch"]
const reads = ["list_mcp_resources", "list_mcp_resource_templates", "read_mcp_resource"]

export function disabled(tools: string[], ruleset: PermissionV1.Ruleset): Set<string> {
  return new Set(
    tools.filter((tool) => {
      const permission = edits.includes(tool) ? "edit" : reads.includes(tool) ? "read" : tool
      const rule = ruleset.findLast((rule) => Wildcard.match(permission, rule.permission))
      return rule?.pattern === "*" && rule.action === "deny"
    }),
  )
}
```

This means:
- `"edit": "deny"` hides the `edit`, `write`, and `apply_patch` tools
- `"read": "deny"` hides the `read` tool plus MCP read tools
  (`list_mcp_resources`, `list_mcp_resource_templates`, `read_mcp_resource`)
- `"edit": { "*.secret": "deny" }` does **not** hide any tools (only blocks
  specific patterns)
- `"bash": "deny"` hides the `bash` tool
- `"bash": { "rm *": "deny" }` does **not** hide `bash`

This behavior affects which tools the model can see and call, making it
user-facing, yet it is not described in the documentation.

(source: packages/opencode/src/permission/index.ts:205-215)
(searched: permissions.md, cli.md, config.md — not found in any)

---

## Undocumented Behavior: Action-Only Permission Keys

The config schema distinguishes two types of permission keys:

- **`Action`** — accepts a flat string only: `"allow"`, `"deny"`, or `"ask"`
- **`Rule`** — accepts either a flat action string or a per-pattern object (`{ "*": "ask", "git *": "allow" }`)

The schema defines several permission keys as `Action`-only, meaning they do NOT support per-pattern granularity:

| Permission       | Schema type | Docs description              |
|------------------|-------------|-------------------------------|
| `todowrite`      | Action      | _(in existing errata above)_  |
| `question`       | Action      | "asking the user questions"   |
| `webfetch`       | Action      | "fetching a URL (matches the URL)" |
| `websearch`      | Action      | "web search (matches the query)" |
| `doom_loop`      | Action      | "triggered when the same tool call repeats 3 times" |

The docs for `webfetch` and `websearch` say they "match" their respective inputs, which implies per-pattern object syntax is supported (like `bash: { "rm *": "deny" }`). In reality, these keys only accept a flat action string:

```json title="opencode.json"
// This works — flat action
{
  "permission": {
    "webfetch": "deny"
  }
}

// This does NOT work — schema will reject the object form
{
  "permission": {
    "webfetch": { "https://evil.com": "deny" }
  }
}
```

For `question` and `doom_loop`, the docs don't claim pattern matching, but listing them alongside `Rule`-typed permissions in a single bullet list without distinction is misleading. Users may reasonably try to use per-pattern object syntax with these keys and get schema validation errors.

The `todowrite` key was previously noted as Action-only in this errata. The same restriction applies to all keys above.

(source: packages/core/src/v1/config/permission.ts:5-32)
(searched: permissions.md cli.md config.md — no mention of Action-only restriction for any key)

---

## Undocumented Behavior: Session-Level Permission Override

The official docs state that "agent rules take precedence" over global config,
but the actual merge order includes a fourth layer beyond what is documented.
Permissions are merged in this order:

1. **Default rules** (built-in per-agent defaults)
2. **User global config** (`permission` in config)
3. **Agent-specific config** (per-agent `permission` overrides)
4. **Session-level permissions** (highest precedence)

Session permissions are merged last via `Permission.merge(agent.permission,
session.permission)`, giving them the highest precedence due to `findLast()`
evaluation. This means session-level rules can override both agent and global
config rules. This mechanism is used internally when launching subagents, and
is also how `opencode run` (non-interactive) sessions work — they inject session-level deny rules for `question`, `plan_enter`, and `plan_exit`. The `--dangerously-skip-permissions` flag is a separate mechanism that auto-approves permission requests rather than injecting deny rules (see below).

The documentation at `permissions.md` only describes three layers (global,
agent, defaults) and omits the session layer entirely.

(source: packages/opencode/src/session/prompt.ts:350,
packages/opencode/src/session/tools.ts:84,
packages/opencode/src/agent/agent.ts:113)
(searched: permissions.md, cli.md, config.md — not found in any)

---

## Corrections: `.env` File Default Is "Ask", Not "Deny"

Official docs state in `permissions.md:149`:

> `read` is `"allow"`, but `.env` files are denied by default:

The example shows:
```json
{
  "read": {
    "*": "allow",
    "*.env": "deny",
    "*.env.*": "deny",
    "*.env.example": "allow"
  }
}
```

The actual default in source code:
```typescript
read: {
  "*": "allow",
  "*.env": "ask",
  "*.env.*": "ask",
  "*.env.example": "allow",
}
```

**The default action for `.env` and `.env.*` files is `"ask"`, not `"deny"`**.
This means the user is prompted for approval, not automatically blocked. The
`"deny"` vs `"ask"` distinction matters because `"deny"` raises a
`PermissionDeniedError` that terminates the tool call, while `"ask"` prompts the
user and allows the operation if approved.

(source: packages/opencode/src/agent/agent.ts:100-102)

---

## Corrections: `question` Default Is `"deny"`, Not `"allow"`

Official docs state in `permissions.md:147`:

> Most permissions default to `"allow"`.

The built-in agent defaults in source code are:

```typescript
const defaults = Permission.fromConfig({
  "*": "allow",
  doom_loop: "ask",
  external_directory: {
    "*": "ask",
    ...
  },
  question: "deny",     // <-- denied by default
  plan_enter: "deny",
  plan_exit: "deny",
  read: {
    "*": "allow",
    "*.env": "ask",
    "*.env.*": "ask",
    "*.env.example": "allow",
  },
})
```

**The `question` permission defaults to `"deny"` in agent built-in defaults.** The two primary agents (build, plan) override this to `"allow"`, which means most user-facing sessions work with the question tool. However, subagents that do **not** explicitly override `question` — including `general` and `explore` — inherit the default `"deny"` and cannot ask the user questions.

This means the following scenario:

- A custom subagent set up via `opencode.json` or markdown with `question: "ask"` will work as expected.
- A subagent that doesn't specify `question` at all will have it silently denied, even though the docs say "most permissions default to `\"allow\"`".

The docs should either:
1. Qualify "most" by listing `question`, `plan_enter`, and `plan_exit` as exceptions.
2. Or clarify that these defaults apply to primary agents, while subagents may have different effective defaults.

(source: packages/opencode/src/agent/agent.ts:87-104)
(searched: permissions.md, agents.md, config.md — no mention of `question` default)

---

## Corrections: Merge Order Documentation Is Incomplete

Official docs state in `permissions.md:180`:

> Agent permissions are merged with the global config, and agent rules take
> precedence.

The full merge order (highest to lowest precedence) is:

| Precedence | Layer                     | Overrides                  | Source                        |
|------------|---------------------------|----------------------------|-------------------------------|
| 1 (highest)| Session rules             | Agent-specific, global,    | `session/prompt.ts:350`       |
|            |                           | defaults                   |                               |
| 2          | Agent-specific config     | Global, defaults           | `agent/agent.ts:262`          |
|            | (user `agent.*.permission`) |                            |                               |
| 3          | User global config        | Builtin agent overrides,   | `agent/agent.ts:113`          |
|            | (`cfg.permission`)        | defaults                   |                               |
| 4          | Builtin agent overrides   | Defaults                   | `agent/agent.ts:113`          |
|            | (hardcoded)               |                            |                               |
| 5 (lowest) | Built-in defaults         | —                          | `agent/agent.ts:87-104`       |

Rows 2-4 are the nuanced breakdown of what gets collapsed into "agent config"
in the simplified two-tier docs description. Key detail: for built-in agents,
user global config (`cfg.permission`) has **higher** precedence than hardcoded
builtin agent overrides (row 4), because `user` is passed last in `merge()`.
But user-specified agent-specific overrides (`cfg.agent.build.permission`) are
merged on top at line 262, making them highest among the config layers.

The session layer is omitted from documentation entirely. This is particularly
relevant for understanding how `opencode run` (non-interactive) sessions work
— they inject session-level deny rules for `question`, `plan_enter`, and
`plan_exit` to prevent interactive tool calls during non-interactive runs.
The `--dangerously-skip-permissions` flag is a **separate mechanism**: it
auto-approves permission requests in the event handler rather than injecting
deny rules. The official docs at `cli.md:378` describe it as "Auto-approve
permissions that are not explicitly denied (dangerous!)."

(source: packages/opencode/src/session/tools.ts:84,
packages/opencode/src/agent/agent.ts:113,
packages/opencode/src/agent/agent.ts:262)

---

## Behavioral Note: Custom Wildcard Matching (Not Minimatch)

Permission patterns use a custom implementation, not minimatch or glob. The
matching logic in `util/wildcard.ts` has these specific behaviors:

- `*` matches zero or more of any character (converted to `.*` regex)
- `?` matches exactly one character (converted to `.`)
- For bash command patterns ending with ` *` (space + asterisk), the trailing
  arguments are made **optional** — `"ls *"` matches both `"ls"` and `"ls -la"`
- On Windows, backslashes are normalized to forward slashes for pattern matching
- All special regex characters in the pattern are escaped before `*` and `?` are
  converted, so literal `.` or `+` in patterns work as expected
- Case-insensitive matching on Windows

This custom implementation is documented at a high level in `permissions.md`
("Permission patterns use simple wildcard matching") but the trailing-space
special case (`"ls *"` matching bare `"ls"`) is only mentioned in a tip
example, not in the wildcards section itself.

(source: packages/opencode/src/util/wildcard.ts:3-19)

---

## Correction: `lsp` Permission Accepts Per-Pattern Object Syntax

Official docs state in `permissions.md:154`:

> `lsp` — running LSP queries (currently non-granular)

The "currently non-granular" note implies `lsp` only supports a flat action string
(`"allow"`, `"ask"`, `"deny"`), like `question` or `doom_loop`. However, the config
schema defines `lsp` as a `Rule`-typed key:

```typescript
// packages/core/src/v1/config/permission.ts:31
lsp: Schema.optional(Rule),  // Rule = Action | Object (per-pattern)
```

Unlike `question`, `webfetch`, or `doom_loop` (which are `Schema.optional(Action)`),
`lsp` accepts the same per-pattern object syntax as `read`, `bash`, and `edit`:

```json title="opencode.json"
{
  "permission": {
    "lsp": {
      "*": "ask",
      "typescript": "allow"
    }
  }
}
```

This is consistent with how `agents.md:445` documents it — `agents.md` lists `lsp`
alongside `read`, `edit`, `glob`, `grep`, `list`, `bash`, `task`, `external_directory`,
and `skill` as keys that "accept either a shorthand action or an object of glob/pattern
→ action for fine-grained control."

The `permissions.md` description should either remove the "(currently non-granular)"
qualifier, or clarify that the granularity limitation is at the tool level (how LSP
tool calls generate patterns for matching), not at the config schema level.

(source: packages/core/src/v1/config/permission.ts:31,
packages/core/src/v1/config/permission.ts:11)
(searched: permissions.md, cli.md, config.md — found in permissions.md with "currently non-granular" qualifier)
