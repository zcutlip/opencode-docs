---
description: Add a permission rule to the project's opencode.json
---

## Permission Request

$ARGUMENTS

## Steps

1. Load the `customize-opencode` skill for schema and validation guidance
2. Read relevant documentation from `docs/` and `docs/errata/` to understand
   how permissions work — especially `docs/permissions.md`,
   `docs/errata/permissions.md`, and any other files relevant to the
   permission being added
3. Read the current `.opencode/opencode.jsonc`
4. Add the permission rule described above, placing it correctly based on
   what the docs say about precedence and patterns
5. If an agent name was specified, add the rule under that agent's
   permission block instead of the top-level `permission` block
6. Preserve all existing config, comments, and structure — only add or modify
   the relevant permission entries
7. Remind the user to quit and restart opencode for changes to take effect
