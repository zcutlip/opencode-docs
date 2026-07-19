---
name: opencode-docs
description: >
  Offline documentation for OpenCode's own features, configuration, and
  behavior. Use when asked how OpenCode works, how to configure it, or
  about any OpenCode-specific feature. Not for general coding questions
  or debugging user application code.
---

## What this provides
Offline documentation mirror of https://opencode.ai/docs, with community-maintained
gap/errata docs that correct or supplement official docs. Gap docs are transparently
merged — you see the complete picture without needing to know they exist.

## How to use
Run the helper script to get documentation:

  ~/.opencode-docs/opencode-docs-helper.sh <topic>

- No arguments → lists all available topics
- `<topic>` → shows that topic's documentation
- `-t` → checks when docs were last updated (freshness check)
- `-t <topic>` → checks freshness, then shows the doc
- `whats new` or `what's new` → recent documentation changes

## Common topics
config, agents, tools, mcp-servers, providers, commands, permissions,
plugins, skills, cli, tui, server, zen, models, policies, keybinds,
themes, formatters, lsp, sdk, custom-tools, rules, and more.
