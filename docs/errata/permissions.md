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

(source: packages/opencode/src/config/permission.ts:42,
packages/opencode/src/tool/todo.ts:26-39,
packages/opencode/src/agent/agent.ts:153)
(searched: permissions.md - not found in any)

---

## Undocumented Permission Type: `list`

The `list` permission key is defined in the config schema as a `Rule`-typed key
(supporting per-pattern granular rules), and is used by the built-in `explore`
subagent to allow file/directory listing operations:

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

(source: packages/opencode/src/config/permission.ts:39,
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

## Undocumented Behavior: `fromConfig()` Key Sorting

The `fromConfig()` function sorts top-level permission keys so that wildcard
entries (e.g., `*`, `mcp_*`) come before specific entries (e.g., `bash`,
`read`). Combined with the `findLast()` evaluation rule, this ensures that
specific tool rules always override the wildcard fallback regardless of JSON
key order in the user's config file.

```typescript
const entries = Object.entries(permission).sort(([a], [b]) => {
  const aWild = a.includes("*")
  const bWild = b.includes("*")
  return aWild === bWild ? 0 : aWild ? -1 : 1
})
```

This sort is **undocumented**. Users who rely on JSON key ordering for
precedence (e.g., placing `"*"` after specific keys in the config object) will
get the correct behavior, but for a different reason than expected — the source
code deliberately discards key order for top-level keys. Note that sub-pattern
order inside a single permission key (e.g., within `bash: { ... }`) is
**preserved**, and `findLast` applies there.

(source: packages/opencode/src/permission/index.ts:290-312)

---

## Undocumented Behavior: Tool Disable Detection

The `disabled()` function determines whether a tool should be hidden from the UI
by checking if the last matching rule has both `pattern: "*"` and `action:
"deny"`. This is a stricter check than a mere "denied" permission — a tool is
only "disabled" (hidden) if it is denied globally, not denied for specific
patterns.

The function also internally normalizes `write` and `apply_patch` to the `edit`
permission, so denying `edit` with a wildcard pattern hides all three tools:

```typescript
const EDIT_TOOLS = ["edit", "write", "apply_patch"];

export function disabled(tools: string[], ruleset: Ruleset): Set<string> {
  const result = new Set<string>()
  for (const tool of tools) {
    const permission = EDIT_TOOLS.includes(tool) ? "edit" : tool
    const rule = ruleset.findLast((rule) => Wildcard.match(permission, rule.permission))
    if (!rule) continue
    if (rule.pattern === "*" && rule.action === "deny") result.add(tool)
  }
  return result
}
```

This means:
- `"edit": "deny"` hides the `edit`, `write`, and `apply_patch` tools
- `"edit": { "*.secret": "deny" }` does **not** hide any tools (only blocks
  specific patterns)
- `"bash": "deny"` hides the `bash` tool
- `"bash": { "rm *": "deny" }` does **not** hide `bash`

This behavior affects which tools the model can see and call, making it
user-facing, yet it is not described in the documentation.

(source: packages/opencode/src/permission/index.ts:318-329)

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
is also how the `--dangerously-skip-permissions` CLI flag works.

The documentation at `permissions.md` only describes three layers (global,
agent, defaults) and omits the session layer entirely.

(source: packages/opencode/src/session/prompt.ts:399,
packages/opencode/src/session/llm.ts:263,
packages/opencode/src/agent/agent.ts:113)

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

## Corrections: Merge Order Documentation Is Incomplete

Official docs state in `permissions.md:180`:

> Agent permissions are merged with the global config, and agent rules take
> precedence.

The full merge order (highest to lowest precedence) is:

| Precedence | Layer           | Overrides          | Source                        |
|------------|-----------------|--------------------|-------------------------------|
| 1 (highest)| Session rules   | Agent, global,     | `session/prompt.ts:399`       |
|            |                 | defaults           |                               |
| 2          | Agent config    | Global, defaults   | `agent/agent.ts:113`          |
| 3          | User config     | Defaults           | `agent/agent.ts:119`          |
| 4 (lowest) | Built-in        | —                  | `agent/agent.ts:87-104`       |
|            | defaults        |                    |                               |

The session layer is omitted from documentation. This is particularly relevant
for understanding how `opencode run --dangerously-skip-permissions` works — it
injects session-level deny rules for `question`, `plan_enter`, and `plan_exit`.

(source: packages/opencode/src/session/prompt.ts:399,
packages/opencode/src/agent/agent.ts:113)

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

(source: packages/opencode/src/util/wildcard.ts:1-19)
